# Установленные инструменты

| Инструмент | Где | Кем | Дата | Примечание |
|---|---|---|---|---|
| — | — | — | — | **Плагины, skills и MCP-серверы не устанавливались.** Ждём вашего одобрения списка из PROD_TOOLS_AND_SKILLS.md. |

Что использовалось для разработки (не плагины Claude Code):
| Инструмент | Версия | Откуда | Зачем |
|---|---|---|---|
| Flutter SDK | 3.50.3 (Dart 3.14.3) | официальный архив Flutter, `/opt/sdk/flutter` контейнера | сборка и тесты PROD |
| Node.js | 22 (предустановлен) | среда | тесты AI-прокси |
| Шрифты Onest, JetBrains Mono | OFL | репозиторий google/fonts | дизайн-система (лицензия в `prod/assets/fonts/OFL.txt`) |

Телеметрия Flutter и Dart отключена (`flutter config --no-analytics`, `dart --disable-analytics`).
