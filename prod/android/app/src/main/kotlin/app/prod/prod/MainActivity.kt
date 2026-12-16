package app.prod.prod

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Bridge for PROD Focus on Android (channel "prod/focus").
 * Usage data comes only from UsageStatsManager after the user grants
 * Usage Access; nothing is collected without that explicit permission.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "prod/focus").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "hasUsageAccess" -> result.success(UsageReader.hasAccess(this))
                    "openUsageAccessSettings" -> {
                        val i = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                        // Android 10+: jump straight to PROD's entry where supported.
                        i.data = Uri.fromParts("package", packageName, null)
                        try { startActivity(i) } catch (e: Exception) { startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)) }
                        result.success(null)
                    }
                    "openBatterySettings" -> {
                        startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        result.success(null)
                    }
                    "installedApps" -> result.success(UsageReader.launcherApps(this))
                    "queryUsage" -> {
                        val from = (call.argument<Number>("from") ?: 0).toLong()
                        val to = (call.argument<Number>("to") ?: System.currentTimeMillis()).toLong()
                        result.success(UsageReader.query(this, from, to))
                    }
                    "currentApp" -> result.success(UsageReader.currentApp(this, 60_000))
                    "startGuard" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 41)
                        }
                        val i = Intent(this, FocusGuardService::class.java).apply {
                            action = FocusGuardService.ACTION_START
                            putExtra("endsAt", (call.argument<Number>("endsAt") ?: 0).toLong())
                            putStringArrayListExtra("blocked", ArrayList(call.argument<List<String>>("blocked") ?: emptyList()))
                            putStringArrayListExtra("allowed", ArrayList(call.argument<List<String>>("allowed") ?: emptyList()))
                            putExtra("strictness", call.argument<String>("strictness") ?: "standard")
                            putExtra("task", call.argument<String>("task") ?: "Focus")
                        }
                        if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                        result.success(null)
                    }
                    "stopGuard" -> {
                        val report = FocusGuardService.takeReport(this)
                        stopService(Intent(this, FocusGuardService::class.java))
                        result.success(report)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("focus_error", e.message, null)
            }
        }
    }
}

object UsageReader {
    fun hasAccess(ctx: Context): Boolean {
        val ops = ctx.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= 29)
            ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), ctx.packageName)
        else @Suppress("DEPRECATION") ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), ctx.packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun label(ctx: Context, pkg: String): String = try {
        val pm = ctx.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    } catch (e: Exception) { pkg }

    fun launcherApps(ctx: Context): List<Map<String, String>> {
        val pm = ctx.packageManager
        val i = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(i, 0)
            .map { it.activityInfo.packageName }
            .distinct()
            .filter { it != ctx.packageName }
            .map { mapOf("id" to it, "name" to label(ctx, it)) }
    }

    private fun isResume(t: Int) = t == UsageEvents.Event.ACTIVITY_RESUMED
    private fun isPause(t: Int) = t == UsageEvents.Event.ACTIVITY_PAUSED || t == UsageEvents.Event.ACTIVITY_STOPPED

    /**
     * Foreground time per package computed from resume/pause events, which is
     * more precise than the bucketed UsageStats totals. Sessions crossing the
     * window edges are clipped to [from, to].
     */
    fun query(ctx: Context, from: Long, to: Long): List<Map<String, Any>> {
        if (!hasAccess(ctx)) return emptyList()
        val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val end = minOf(to, System.currentTimeMillis())
        val events = usm.queryEvents(from - 3 * 3600_000L, end)
        val e = UsageEvents.Event()
        val fg = HashMap<String, Long>()
        val launches = HashMap<String, Int>()
        val first = HashMap<String, Long>()
        val last = HashMap<String, Long>()
        var curPkg: String? = null
        var curStart = 0L
        fun close(at: Long) {
            val p = curPkg ?: return
            val s = maxOf(curStart, from)
            val t = minOf(at, end)
            if (t > s) {
                fg[p] = (fg[p] ?: 0L) + (t - s)
                if (!first.containsKey(p)) first[p] = s
                last[p] = t
            }
            curPkg = null
        }
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            val t = e.eventType
            if (isResume(t)) {
                if (curPkg != e.packageName) {
                    close(e.timeStamp)
                    if (e.timeStamp >= from) launches[e.packageName] = (launches[e.packageName] ?: 0) + 1
                    curPkg = e.packageName
                    curStart = e.timeStamp
                }
            } else if (isPause(t) && e.packageName == curPkg) {
                close(e.timeStamp)
            } else if (t == UsageEvents.Event.SCREEN_NON_INTERACTIVE || t == UsageEvents.Event.DEVICE_SHUTDOWN) {
                close(e.timeStamp)
            }
        }
        // Still in front at query time.
        close(end)
        return fg.filter { it.value > 0 }.map { (pkg, ms) ->
            mapOf(
                "id" to pkg,
                "name" to label(ctx, pkg),
                "foregroundMs" to ms,
                "launches" to (launches[pkg] ?: 0),
                "first" to (first[pkg] ?: 0L),
                "last" to (last[pkg] ?: 0L)
            )
        }
    }

    /** Package currently in the foreground, from events in the last [windowMs]. */
    fun currentApp(ctx: Context, windowMs: Long): String? {
        if (!hasAccess(ctx)) return null
        val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(now - windowMs, now)
        val e = UsageEvents.Event()
        var cur: String? = null
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            if (isResume(e.eventType)) cur = e.packageName
            else if (isPause(e.eventType) && e.packageName == cur) cur = null
        }
        return cur
    }
}
