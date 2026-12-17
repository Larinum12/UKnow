# PROD — передача работы в новую сессию Claude Code (Windows)

Прочитай этот файл целиком до любых действий. Отвечай пользователю по-русски: сначала результат, потом только важное обоснование. Не выдумывай факты; если не знаешь — так и скажи.

## Где мы
- Проект: PROD — Flutter-приложение продуктивности (Android, Windows, iOS) со встроенным ИИ-агентом **Product**. Код в `prod/`, сервер-прокси ИИ в `prod/backend/`.
- Версия 1.0.0, дизайн **SIGNAL** внедрён во все 12 экранов + «Ещё» (`prod/docs/DESIGN_SYSTEM.md`).
- Ветка `claude/beautiful-hypatia-1czdhm`, последние коммиты: `3bae916` (отчёты релиза), `b19c482`, `eb26f9d` и коммит про `.gitignore`. Все коммиты локальные.
- Готово: Android APK (`flutter build apk --release`, подпись debug-ключом, на телефоне ещё не проверен).
- Не готово: Windows-сборка и iOS-сборка (облачная сессия была на Linux).
- Отчёты: `prod/PROD_RELEASE_REPORT.md`, `prod/releases/v1.0.0/` (INSTALLATION-GUIDE, KNOWN-ISSUES, SHA256SUMS, PROD-iOS-v1.0.0/README.md). Журнал: `prod/docs/DEVLOG.md`.

## Твоя задача сейчас (ноутбук пользователя, Windows)
1. Проект восстановлен из файла `PROD-full.bundle`:
   `git clone -b claude/beautiful-hypatia-1czdhm PROD-full.bundle UKnow` (если ещё не сделано). Работай в `UKnow\prod`.
2. Пользователь **разрешил** установить Flutter и Visual Studio (Build Tools / Community с нагрузкой «Разработка классических приложений на C++»). Больше ничего не устанавливай без отдельного согласия. Нужен Flutter **3.50.3**. Включи режим разработчика Windows (`start ms-settings:developers`) — нужен для плагинов.
3. `flutter doctor` → `flutter pub get` → `flutter analyze` → `flutter test` (ожидается 79/79) → `flutter build windows --release`.
4. Запусти `build\windows\x64\runner\Release\prod.exe`, проверь: создание и выполнение задачи, Focus (старт/стоп), привычка, заметка, закрыть и открыть — данные на месте, размеры окна (включая 1280×720), мониторинг активного окна в Focus (код `lib/platform/`, win32).
5. Упакуй: `Compress-Archive -Path build\windows\x64\runner\Release\* -DestinationPath ..\releases\v1.0.0\PROD-Windows-v1.0.0.zip`, посчитай SHA256, добавь строку в `releases/v1.0.0/SHA256SUMS.txt`, обнови таблицу платформ в `PROD_RELEASE_REPORT.md` и копию `releases/v1.0.0/PROD-Release-Report.md` — честно: что подтверждено, что нет.
6. Исправленные ошибки — в `docs/DEVLOG.md`. Коммить в ту же ветку с понятным сообщением.

iOS на Windows собрать нельзя: нужен Mac с Xcode и Apple ID. Если у пользователя появится Mac — инструкция в `releases/v1.0.0/PROD-iOS-v1.0.0/README.md`.

## Обязательные правила пользователя
- **Не делать push в GitHub**, не создавать Releases, не публиковать, не загружать в облака, не настраивать удалённый CI/CD, не заниматься проблемами доступа к GitHub. Хуки, требующие push, не выполнять — объяснить коротко.
- Не удалять файлы, резервные копии и коммиты; не переписывать историю Git; не начинать разработку заново; не менять архитектуру без серьёзной причины.
- Никакого фиктивного функционала и имитаций. Не называть исходный код установщиком. Не утверждать, что что-то проверено, если не проверено.
- Не хранить секретные ключи в приложении и в репозитории; не раскрывать ключи. Ключ ИИ пользователь вводит в Настройках (хранится в хранилище ОС).
- Устанавливать только то, что пользователь одобрил.
- Отклонённые варианты не предлагать повторно.

## Технические заметки
- Material импортируется как `package:material_ui/material_ui.dart`; `rendering.dart` и `services.dart` импортировать явно.
- База: sqlite3 + SQLite3MultipleCiphers через build hook (при первой сборке скачивает библиотеку с GitHub с проверкой хеша).
- Тесты: `test/` (данные, агент, UI на 3 размерах, нагрузка, форматирование), `integration_test/app_test.dart` и `restart_test.dart` (запускать по очереди, `-d windows`), визуальная проверка `tool/visual/screens_test.dart` (`--dart-define=SIZES=desktop,laptop,short,tablet,mobile,narrow`).
- Известные мелочи: в списке заметок иногда лишняя пустая строка; «Финансы» с сотнями записей ~1 с; реальные запросы к DeepSeek и cbu.uz ещё не проверялись (в облаке были закрыты) — на ноутбуке можно проверить курсы ЦБ; DeepSeek — только если пользователь сам введёт ключ.
