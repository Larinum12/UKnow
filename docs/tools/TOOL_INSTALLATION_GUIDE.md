# Установка одобренных инструментов

Выполнять **только после вашего «да»**. Команды для локального Claude Code (CLI или desktop).

## 1. Dart & Flutter MCP
Нужен Dart SDK ≥ 3.9 (входит во Flutter).
```bash
claude mcp add --transport stdio dart -- dart mcp-server
claude mcp list            # проверка: dart — connected
```

## 2. Flutter agent plugin
```bash
claude plugin marketplace add flutter/agent-plugins
claude plugin install dart-flutter@dart-flutter
```
Если имя не найдено, посмотрите точное имя: `claude plugin marketplace list` или docs.flutter.dev/ai/agent-skills.

## 3. Официальные плагины Anthropic (по необходимости)
```bash
claude plugin install code-review@claude-plugins-official
claude plugin install frontend-design@claude-plugins-official
```

## Откат
```bash
claude mcp remove dart
claude plugin uninstall <имя>
```

## Проверка после установки
1. `claude mcp list` / `claude plugin list`.
2. Открыть `prod/`, попросить «проанализируй проект через Dart MCP» — должен вызваться инструмент MCP, а не `flutter analyze` в shell.
3. Записать результат в INSTALLED_TOOLS.md.
