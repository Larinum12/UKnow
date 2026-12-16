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
flutter analyze
flutter test                                   # 79 тестов: данные, агент, UI, нагрузка
xvfb-run -a flutter test integration_test/app_test.dart -d linux       # сквозной тест реального приложения
xvfb-run -a flutter test integration_test/restart_test.dart -d linux   # повторный запуск: данные на месте
flutter run -d windows                         # или android / ios
```
Нужен Flutter 3.50.3. Шифрование базы подключается автоматически: build hook пакета `sqlite3` берёт SQLite3MultipleCiphers.

## Сборки v1.0.0
Готовые файлы и отчёты лежат в [`releases/v1.0.0/`](releases/v1.0.0/). Как собрать и установить на Android, Windows и iOS, описано в [INSTALLATION-GUIDE](releases/v1.0.0/INSTALLATION-GUIDE.md). Известные ограничения — в [KNOWN-ISSUES](releases/v1.0.0/KNOWN-ISSUES.md).

## AI
- Свой ключ DeepSeek: Настройки → Product (ключ хранится только в хранилище ОС).
- Или свой сервер: [`backend/`](backend/README.md) (Cloudflare Worker, ключ на сервере, квоты).

## Документация
[Архитектура и решения](docs/ARCHITECTURE.md) · [Дизайн-система](docs/DESIGN_SYSTEM.md) · [Focus по платформам](docs/FOCUS_PLATFORMS.md) · [Данные и бэкап](docs/DATA_AND_BACKUP.md) · [Product](docs/PRODUCT_AGENT.md) · [Дорожная карта](docs/ROADMAP.md) · [Аудит репозитория](docs/AUDIT.md) · [Журнал разработки](docs/DEVLOG.md)
