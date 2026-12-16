# PROD

Кроссплатформенное приложение для продуктивности и саморазвития: Focus, задачи, проекты, цели, заметки, привычки, календарь, аналитика, финансы и встроенный AI-агент **Product**.

Платформы: **Android · Windows · iOS** (macOS предусмотрен архитектурой).

## Что внутри
- **Главный экран**: настраиваемые виджеты (добавить, убрать, ширина, порядок).
- **Focus**: Pomodoro, глубокий фокус, профили и уровни контроля. Реальный мониторинг приложений на Android и Windows; на iOS — честный fallback ([подробно](docs/FOCUS_PLATFORMS.md)).
- **Product**: агент, который действует через 28 проверяемых инструментов, с подтверждением, журналом и отменой ([подробно](docs/PRODUCT_AGENT.md)).
- **Local-First**: зашифрованная SQLite на устройстве; экспорт и импорт `.prodbackup` с паролем, слиянием и разрешением конфликтов ([подробно](docs/DATA_AND_BACKUP.md)).
- **Курсы валют**: официальные курсы ЦБ Республики Узбекистан с конвертером и историей.

## Запуск для разработки
```bash
flutter pub get
flutter test            # 60 тестов: данные, агент, UI на 3 размерах
flutter run -d windows  # или android / ios
```
Нужен Flutter 3.50.3. Шифрование базы собирается автоматически (build hooks `sqlite3` → SQLite3MultipleCiphers).

## Сборки
GitHub Actions (`.github/workflows/prod.yml`) на каждый push в `prod/`:
- `prod-android-apk`: APK по архитектурам (подписан debug-ключом, для установки вручную);
- `prod-windows-x64`: zip, распаковать и запустить `prod.exe`;
- `prod-ios-unsigned`: сборка без подписи (проверка компиляции; для iPhone нужен Apple Developer аккаунт).

## AI
- Свой ключ DeepSeek: Настройки → Product (ключ хранится только в хранилище ОС).
- Или свой сервер: [`backend/`](backend/README.md) (Cloudflare Worker, ключ на сервере, квоты).

## Документация
[Архитектура и решения](docs/ARCHITECTURE.md) · [Дизайн-система](docs/DESIGN_SYSTEM.md) · [Focus по платформам](docs/FOCUS_PLATFORMS.md) · [Данные и бэкап](docs/DATA_AND_BACKUP.md) · [Product](docs/PRODUCT_AGENT.md) · [Дорожная карта](docs/ROADMAP.md) · [Аудит репозитория](docs/AUDIT.md) · [Журнал разработки](docs/DEVLOG.md)
