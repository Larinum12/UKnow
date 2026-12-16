# PROD 1.0.0 для iPhone — сборка

**Готового установочного файла для iOS нет.** Сборка под iPhone возможна только на macOS с Xcode, а для установки на телефон нужна подпись Apple. Работа велась в среде Linux, поэтому iOS-сборка **не выполнялась и не проверялась**. Проект для сборки находится в `../PROD-Source-v1.0.0.zip`, в папке `ios/`.

## Что нужно
- Mac с актуальными macOS и Xcode (Xcode → Settings → Platforms → iOS).
- Flutter 3.50.3 (docs.flutter.dev → macOS → iOS). Затем `flutter doctor`.
- Apple ID:
  - бесплатный: установка на свой iPhone, сборка работает 7 дней, затем её нужно переустановить из Xcode;
  - Apple Developer Program (платный): установка на год и TestFlight.
- iPhone с iOS 15 или новее и кабель. На iPhone нужно включить **Настройки → Конфиденциальность и безопасность → Режим разработчика**.

## Шаги
```bash
unzip PROD-Source-v1.0.0.zip && cd PROD-Source-v1.0.0
flutter pub get
flutter build ios --release --no-codesign   # проверка, что проект компилируется
open ios/Runner.xcworkspace
```
В Xcode:
1. Выберите Runner → Signing & Capabilities. В поле Team укажите свой Apple ID.
2. Если `app.prod.prod` занят, замените Bundle Identifier на уникальный, например `com.<ваше-имя>.prod`.
3. Подключите iPhone, выберите его как устройство и нажмите Run. Сборка и установка — в release-конфигурации: **Product → Scheme → Edit Scheme → Run → Build Configuration → Release**.
4. При первом запуске iPhone попросит доверять разработчику: **Настройки → Основные → VPN и управление устройством**.

Вместо шагов в Xcode можно выполнить в терминале `flutter run --release -d <iPhone>`, когда подпись уже настроена.

Для TestFlight (нужен платный аккаунт): `flutter build ipa`, затем загрузите `build/ios/ipa/*.ipa` через Transporter.

## Ограничения iOS
- Focus работает: таймер, режимы, профили, история, уведомление «Вы вышли из Focus».
- Экранное время и список открытых приложений Apple сторонним приложениям не даёт. Блокировка приложений требует entitlement Family Controls по запросу у Apple. Подробно — `docs/FOCUS_PLATFORMS.md`.
- Ключ базы и ключ ИИ хранятся в Keychain.
