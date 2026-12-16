package app.prod.prod

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import org.json.JSONObject

/**
 * Foreground service that runs only during a user-started focus session.
 * Every 3 s it reads the foreground package via UsageStatsManager; when the
 * user opens an app they marked as distracting, it posts a reminder
 * (and optionally vibrates) according to the chosen strictness.
 * It never blocks apps and never reads app content.
 */
class FocusGuardService : Service() {
    companion object {
        const val ACTION_START = "app.prod.prod.FOCUS_START"
        private const val CH_ONGOING = "focus_ongoing"
        private const val CH_ALERT = "focus_alert"
        private const val ID_ONGOING = 7001
        private const val ID_ALERT = 7002
        private const val PREFS = "prod_focus_guard"
        private const val TICK_MS = 3000L

        /** Returns and clears the accumulated report (null if no session ran). */
        fun takeReport(ctx: Context): Map<String, Any>? {
            val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val raw = p.getString("report", null) ?: return null
            p.edit().remove("report").apply()
            val j = JSONObject(raw)
            val apps = HashMap<String, Long>()
            val ja = j.optJSONObject("apps")
            ja?.keys()?.forEach { k -> apps[k] = ja.getLong(k) }
            return mapOf("distractions" to j.optInt("distractions"), "distractionMs" to j.optLong("distractionMs"), "apps" to apps)
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var endsAt = 0L
    private var blocked = setOf<String>()
    private var allowed = setOf<String>()
    private var strictness = "standard"
    private var task = "Focus"
    private var distractions = 0
    private var distractionMs = 0L
    private val apps = HashMap<String, Long>()
    private var currentDistraction: String? = null
    private var distractedSince = 0L
    private var alertsThis = 0
    private var lastAlert = 0L

    private val tick = object : Runnable {
        override fun run() {
            step()
            if (System.currentTimeMillis() < endsAt) handler.postDelayed(this, TICK_MS) else stopSelf()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action != ACTION_START) return START_NOT_STICKY
        endsAt = intent.getLongExtra("endsAt", System.currentTimeMillis() + 25 * 60_000)
        blocked = (intent.getStringArrayListExtra("blocked") ?: arrayListOf()).toSet()
        allowed = (intent.getStringArrayListExtra("allowed") ?: arrayListOf()).toSet()
        strictness = intent.getStringExtra("strictness") ?: "standard"
        task = intent.getStringExtra("task") ?: "Focus"
        distractions = 0; distractionMs = 0; apps.clear(); currentDistraction = null
        channels()
        val n = ongoing()
        if (Build.VERSION.SDK_INT >= 34) startForeground(ID_ONGOING, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        else startForeground(ID_ONGOING, n)
        handler.removeCallbacks(tick)
        handler.post(tick)
        return START_NOT_STICKY
    }

    private fun isDistracting(pkg: String): Boolean {
        if (pkg == packageName) return false
        if (blocked.contains(pkg)) return true
        if (allowed.isNotEmpty()) return !allowed.contains(pkg) && !isLauncherOrSystemUi(pkg)
        return false
    }

    private fun isLauncherOrSystemUi(pkg: String) =
        pkg == "com.android.systemui" || pkg.contains("launcher") || pkg == "com.google.android.apps.nexuslauncher"

    private fun step() {
        val pkg = UsageReader.currentApp(this, 60_000) ?: run { currentDistraction = null; save(); return }
        apps[pkg] = (apps[pkg] ?: 0L) + TICK_MS
        val now = System.currentTimeMillis()
        if (isDistracting(pkg)) {
            if (currentDistraction != pkg) {
                currentDistraction = pkg
                distractions++
                distractedSince = now
                alertsThis = 0
                alert(true, pkg)
            } else {
                distractionMs += TICK_MS
                val every = when (strictness) { "soft" -> 0L; "strict" -> 20_000L; else -> 60_000L }
                val cap = if (strictness == "strict") 10 else 2
                if (every > 0 && now - lastAlert >= every && alertsThis < cap) alert(false, pkg)
            }
        } else currentDistraction = null
        save()
    }

    private fun alert(first: Boolean, pkg: String) {
        alertsThis++
        lastAlert = System.currentTimeMillis()
        val mins = ((System.currentTimeMillis() - distractedSince) / 60_000).toInt()
        val text = if (first) {
            if (distractions > 1) "Ты снова отвлёкся. Вернись к задаче, которую сам выбрал: $task"
            else "Ты теряешь фокус. Вернись к своей цели: $task"
        } else "Ты уже ${if (mins > 0) "$mins мин" else "минуту"} в ${UsageReader.label(this, pkg)}. Отвлечений: $distractions."
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CH_ALERT) else @Suppress("DEPRECATION") Notification.Builder(this)
        val n = b.setSmallIcon(R.mipmap.ic_launcher).setContentTitle("PROD Focus").setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text)).setContentIntent(open).setAutoCancel(true)
            .setCategory(Notification.CATEGORY_REMINDER).build()
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(ID_ALERT, n)
        if (strictness != "soft") vibrate()
    }

    private fun vibrate() {
        val v: Vibrator = if (Build.VERSION.SDK_INT >= 31)
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        else @Suppress("DEPRECATION") (getSystemService(Context.VIBRATOR_SERVICE) as Vibrator)
        if (Build.VERSION.SDK_INT >= 26) v.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 180, 120, 180), -1))
        else @Suppress("DEPRECATION") v.vibrate(400)
    }

    private fun save() {
        val j = JSONObject()
        j.put("distractions", distractions)
        j.put("distractionMs", distractionMs)
        val ja = JSONObject()
        apps.forEach { (k, v) -> ja.put(k, v) }
        j.put("apps", ja)
        getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("report", j.toString()).apply()
    }

    private fun channels() {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.createNotificationChannel(NotificationChannel(CH_ONGOING, "Сессия Focus", NotificationManager.IMPORTANCE_LOW))
        nm.createNotificationChannel(NotificationChannel(CH_ALERT, "Отвлечения Focus", NotificationManager.IMPORTANCE_HIGH).apply { enableVibration(true) })
    }

    private fun ongoing(): Notification {
        val open = PendingIntent.getActivity(this, 1, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CH_ONGOING) else @Suppress("DEPRECATION") Notification.Builder(this)
        return b.setSmallIcon(R.mipmap.ic_launcher).setContentTitle("Focus: $task")
            .setContentText("PROD отмечает отвлекающие приложения во время сессии")
            .setUsesChronometer(true).setWhen(System.currentTimeMillis()).setOngoing(true).setContentIntent(open).build()
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        save()
        super.onDestroy()
    }
}
