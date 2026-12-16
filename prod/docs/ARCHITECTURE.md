# PROD: архитектура и журнал решений

PROD — кроссплатформенное приложение для продуктивности и саморазвития. **Product** — встроенный AI-агент внутри PROD; это не название приложения.

Платформы первой версии: **Android, Windows, iOS**. macOS в архитектуре предусмотрен (Flutter target, ветки `Platform.isMacOS` в платформенном слое), но не собирается.

## 1. Стек и обоснование

| Слой | Решение | Почему | Отклонённые варианты |
|---|---|---|---|
| UI и логика | **Flutter 3.50.3 / Dart 3.14** | Один код для Android, Windows и iOS с нативной компиляцией (AOT). Свой рендер даёт одинаковый дизайн на всех ОС. FFI и MethodChannel открывают доступ к Win32 и Android API, которые нужны Focus. | React Native: Windows-таргет слабее, а доступ к Win32 сложнее. Kotlin Multiplatform: UI на iOS и Windows менее зрелый. Electron/Tauri: нет iOS и Android-сервисов. |
| Material | пакет `material_ui` | В Flutter 3.50 Material вынесен из SDK, `flutter/material.dart` устарел. | — |
| Хранилище | **SQLite через `package:sqlite3` 3.9 + SQLite3MultipleCiphers** (build hooks, `source: sqlite3mc`) | Зашифрованная база на всех трёх ОС без отдельных нативных библиотек. Схема и миграции полностью под контролем. | `sqlcipher_flutter_libs` (EOL), Drift (лишний генератор кода; свой слой занимает ~300 строк), Isar/Hive (нет SQL-аналитики). |
| Ключи | `flutter_secure_storage` (Keystore / DPAPI / Keychain) | Ключ базы и API-ключ хранятся только в хранилище ОС. | Хранить в файле — только как dev-fallback на Linux. |
| Криптография бэкапа | `cryptography` (PBKDF2-SHA256 310 000 итераций, AES-256-GCM) | Чистый Dart, работает одинаково на всех ОС. | — |
| Уведомления | `flutter_local_notifications` 23 | Android-каналы, iOS time-sensitive, Windows toast. | — |
| Focus Android | Kotlin: `UsageStatsManager` + foreground service `FocusGuardService` | Единственный официальный способ узнать активное приложение. | AccessibilityService — риск отказа в Google Play. |
| Focus Windows | Dart FFI → Win32 (`GetForegroundWindow`, `QueryFullProcessImageName`, `GetLastInputInfo`) | Реальное отслеживание без нативного плагина. | — |
| Focus iOS | Жизненный цикл приложения + уведомление | Screen Time API требует entitlement Family Controls и не отдаёт данные наружу (см. FOCUS_PLATFORMS.md). | — |
| AI | OpenAI-совместимый Chat Completions (DeepSeek) | Дёшево, есть tool calling. Провайдер меняется через конфиг. | — |
| AI-сервер | Cloudflare Worker (`backend/`) | Ключ провайдера остаётся на сервере. Квоты на установку. Бесплатный тариф без своего сервера. | Свой VPS: нужна поддержка. |
| Графики | свои `CustomPainter` | Полный контроль над стилем «deep space». Без тяжёлых зависимостей. | fl_chart и др. |

## 2. Слои

```
lib/
  main.dart                 запуск, локаль ru, экран фатальной ошибки
  app/        services.dart корень композиции (Services, AppScope), секреты, safety-бэкапы
              shell.dart    навигация: rail ≥960 px, нижняя панель с орбом Focus на телефоне
  design/                   токены, тема, компоненты, графики, markdown
  data/       schema.dart   миграции (user_version), список сущностей
              db.dart       Db: CRUD, soft delete, журнал undo, savepoint-транзакции, watch()
  domain/     workspace     задачи/проекты/цели/привычки/заметки/события/финансы
              analytics     экранное время, фокус, план/факт, категории приложений
              focus_engine  таймер, режимы, строгость, отвлечения, восстановление после сбоя
              currency      курсы ЦБ РУз, кэш, история
  backup/                   .prodbackup: экспорт, шифрование, предпросмотр, слияние
  agent/                    Product: LLM-клиент, инструменты, специалисты, оркестратор
  platform/                 уведомления, FocusPlatform (Android/Windows/Noop)
  features/                 экраны
```

Правила:
- UI не пишет в базу напрямую: только через `Workspace` и сервисы. Product пишет только через инструменты из `agent/tools.dart`, у которых валидируются аргументы. Сырого SQL у агента нет.
- Каждая запись хранит `id` (UUID v4), `created_at`, `updated_at`, `deleted_at` (tombstone), `device_id` и `version`. Этого достаточно для слияния между устройствами и будущей синхронизации.
- `Db.watch(tables)` возвращает `Listenable`, и экраны перерисовываются при изменении своих таблиц.

## 3. Журнал решений (ADR)

| # | Дата | Решение | Причина |
|---|---|---|---|
| 1 | 2026-12 | Не использовать Personal OS и не воспроизводить его по памяти | Требование ТЗ. Кода Personal OS в доступных репозиториях нет (см. AUDIT.md). |
| 2 | 2026-12 | Flutter | §1 |
| 3 | 2026-12 | Код в `prod/` репозитория UKnow, ветка `claude/beautiful-hypatia-1czdhm` | Сессии доступен только этот репозиторий; создавать новый — отдельное решение владельца. Перенос — `git subtree split -P prod`. |
| 4 | 2026-12 | Шифрование базы через SQLite3MultipleCiphers | `sqlcipher_flutter_libs` в EOL. Тест подтверждает, что без ключа файл не читается. |
| 5 | 2026-12 | Свой слой данных вместо Drift | Меньше зависимостей и кодогенерации; журнал undo встроен в CRUD. |
| 6 | 2026-12 | Агент действует только через 28 инструментов с уровнями read / routine / sensitive | Требование ТЗ: никакого прямого доступа к базе, всё логируется и отменяется. |
| 7 | 2026-12 | Модель по умолчанию `deepseek-v4-flash` | По найденной информации, псевдонимы `deepseek-chat` и `deepseek-reasoner` выводятся из обращения. Перед релизом сверить с docs.deepseek.com; модель меняется в настройках без пересборки. |
| 8 | 2026-12 | На iOS Focus работает без мониторинга чужих приложений | Ограничение платформы. Честный fallback: уведомление при уходе из приложения. |
| 9 | 2026-12 | В UI нет эмодзи и редких символов, только иконки | Наборы глифов на Android, Windows и iOS разные; найдено скриншот-тестом. |
| 10 | 2026-12 | Виджеты главного экрана создаются без `const` | Иначе `ListenableBuilder` не перерисовывал их при изменении данных; найдено UI-тестом. |
| 11 | 2026-12 | Сборки делает GitHub Actions | В контейнере разработки нет Android SDK, Windows и macOS. |

## 4. Как проверяется

- `flutter analyze`: 0 ошибок и предупреждений.
- `flutter test`: 60 тестов.
  - `data_test` (13): шифрование, tombstones, повторы задач, каскады, привычки, цели, заметки, аналитика, бэкап с шифрованием и слиянием, защита от подделки.
  - `agent_test` (10): подтверждения, уровни автономии, области данных, валидация, лимит шагов, бюджет, недоверенный контент, undo.
  - `ui_test` (37): все 11 разделов на телефоне, планшете и десктопе без исключений и переполнений; плюс сценарии быстрой задачи, отметки выполнения, правки главного экрана, привычки и запуска Focus.
- `backend`: `npm test`, 7 тестов прокси.
- CI: `.github/workflows/prod.yml` — анализ и тесты, затем APK, Windows zip и iOS без подписи.
