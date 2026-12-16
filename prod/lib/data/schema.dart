/// PROD local schema.
///
/// Every syncable entity table shares the same metadata columns so that the
/// backup/merge engine can treat all of them uniformly:
///   id TEXT PK (UUID v4 or a deterministic natural key),
///   created_at / updated_at INTEGER (ms since epoch, UTC),
///   deleted_at INTEGER NULL (tombstone, never hard-delete synced rows),
///   device_id TEXT (origin of the last change), version INTEGER.
///
/// Migrations are append-only. Never edit a shipped migration; add a new one.
library;

const metaColumns = '''
  id TEXT PRIMARY KEY NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  device_id TEXT NOT NULL,
  version INTEGER NOT NULL DEFAULT 1''';

/// Tables exported in a .prodbackup, in dependency order.
const entityTables = <String>[
  'goals',
  'projects',
  'tasks',
  'habits',
  'habit_logs',
  'notes',
  'note_revisions',
  'events',
  'focus_profiles',
  'focus_sessions',
  'app_usage',
  'app_categories',
  'finance_entries',
  'conversations',
  'messages',
  'agent_actions',
];

/// Columns holding JSON-encoded values.
const jsonColumns = <String, Set<String>>{
  'tasks': {'tags'},
  'notes': {'tags'},
  'focus_profiles': {'allowed_apps', 'blocked_apps'},
  'focus_sessions': {'apps'},
  'messages': {'tool_calls'},
  'agent_actions': {'args', 'undo'},
};

final migrations = <List<String>>[
  // v1 — initial schema.
  [
    '''CREATE TABLE goals ($metaColumns,
      title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
      horizon TEXT NOT NULL DEFAULT 'mid', category TEXT NOT NULL DEFAULT 'general',
      target_value REAL, current_value REAL NOT NULL DEFAULT 0, unit TEXT,
      due_date TEXT, priority INTEGER NOT NULL DEFAULT 1,
      status TEXT NOT NULL DEFAULT 'active')''',
    '''CREATE TABLE projects ($metaColumns,
      title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'active', goal_id TEXT,
      start_date TEXT, due_date TEXT, priority INTEGER NOT NULL DEFAULT 1,
      color INTEGER)''',
    '''CREATE TABLE tasks ($metaColumns,
      title TEXT NOT NULL, notes TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'todo', priority INTEGER NOT NULL DEFAULT 1,
      due_date TEXT, scheduled_at INTEGER, estimate_minutes INTEGER,
      project_id TEXT, goal_id TEXT, parent_id TEXT,
      tags TEXT NOT NULL DEFAULT '[]', recurrence TEXT NOT NULL DEFAULT 'none',
      remind_at INTEGER, completed_at INTEGER,
      spent_seconds INTEGER NOT NULL DEFAULT 0, sort REAL NOT NULL DEFAULT 0)''',
    'CREATE INDEX tasks_due ON tasks(due_date)',
    'CREATE INDEX tasks_project ON tasks(project_id)',
    'CREATE INDEX tasks_parent ON tasks(parent_id)',
    '''CREATE TABLE habits ($metaColumns,
      title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
      target_per_week INTEGER NOT NULL DEFAULT 7, goal_id TEXT,
      remind_time TEXT, color INTEGER, archived INTEGER NOT NULL DEFAULT 0)''',
    // id = '<habit_id>:<yyyy-MM-dd>' — deterministic so merges never duplicate.
    '''CREATE TABLE habit_logs ($metaColumns,
      habit_id TEXT NOT NULL, day TEXT NOT NULL, count INTEGER NOT NULL DEFAULT 1)''',
    'CREATE INDEX habit_logs_habit ON habit_logs(habit_id, day)',
    '''CREATE TABLE notes ($metaColumns,
      title TEXT NOT NULL, body TEXT NOT NULL DEFAULT '',
      folder TEXT NOT NULL DEFAULT '', tags TEXT NOT NULL DEFAULT '[]',
      pinned INTEGER NOT NULL DEFAULT 0, favorite INTEGER NOT NULL DEFAULT 0)''',
    '''CREATE TABLE note_revisions ($metaColumns,
      note_id TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL)''',
    'CREATE INDEX note_revisions_note ON note_revisions(note_id)',
    '''CREATE TABLE events ($metaColumns,
      title TEXT NOT NULL, starts_at INTEGER NOT NULL, ends_at INTEGER NOT NULL,
      kind TEXT NOT NULL DEFAULT 'event', task_id TEXT,
      notes TEXT NOT NULL DEFAULT '', remind_minutes INTEGER)''',
    'CREATE INDEX events_start ON events(starts_at)',
    '''CREATE TABLE focus_profiles ($metaColumns,
      name TEXT NOT NULL, allowed_apps TEXT NOT NULL DEFAULT '[]',
      blocked_apps TEXT NOT NULL DEFAULT '[]', strictness TEXT NOT NULL DEFAULT 'standard',
      focus_minutes INTEGER NOT NULL DEFAULT 25, break_minutes INTEGER NOT NULL DEFAULT 5,
      mode TEXT NOT NULL DEFAULT 'pomodoro')''',
    '''CREATE TABLE focus_sessions ($metaColumns,
      started_at INTEGER NOT NULL, ended_at INTEGER,
      planned_minutes INTEGER NOT NULL, focused_seconds INTEGER NOT NULL DEFAULT 0,
      task_id TEXT, project_id TEXT, goal_id TEXT, profile_id TEXT,
      mode TEXT NOT NULL DEFAULT 'pomodoro', strictness TEXT NOT NULL DEFAULT 'standard',
      distractions INTEGER NOT NULL DEFAULT 0, distraction_seconds INTEGER NOT NULL DEFAULT 0,
      apps TEXT NOT NULL DEFAULT '{}', outcome TEXT NOT NULL DEFAULT 'running',
      comment TEXT NOT NULL DEFAULT '', platform TEXT NOT NULL DEFAULT '')''',
    'CREATE INDEX focus_sessions_start ON focus_sessions(started_at)',
    // id = '<device_id>:<day>:<app_id>' — one row per device/day/app.
    '''CREATE TABLE app_usage ($metaColumns,
      day TEXT NOT NULL, app_id TEXT NOT NULL, app_name TEXT NOT NULL,
      foreground_seconds INTEGER NOT NULL DEFAULT 0, active_seconds INTEGER NOT NULL DEFAULT 0,
      launches INTEGER NOT NULL DEFAULT 0, first_used INTEGER, last_used INTEGER,
      source TEXT NOT NULL)''',
    'CREATE INDEX app_usage_day ON app_usage(day)',
    // id = app_id.
    '''CREATE TABLE app_categories ($metaColumns,
      category TEXT NOT NULL, display_name TEXT)''',
    '''CREATE TABLE finance_entries ($metaColumns,
      kind TEXT NOT NULL, amount REAL NOT NULL, currency TEXT NOT NULL DEFAULT 'UZS',
      category TEXT NOT NULL DEFAULT 'other', note TEXT NOT NULL DEFAULT '',
      occurred_on TEXT NOT NULL)''',
    '''CREATE TABLE conversations ($metaColumns, title TEXT NOT NULL)''',
    '''CREATE TABLE messages ($metaColumns,
      conversation_id TEXT NOT NULL, role TEXT NOT NULL, content TEXT NOT NULL DEFAULT '',
      tool_calls TEXT, tool_call_id TEXT)''',
    'CREATE INDEX messages_conv ON messages(conversation_id, created_at)',
    '''CREATE TABLE agent_actions ($metaColumns,
      conversation_id TEXT, tool TEXT NOT NULL, args TEXT NOT NULL,
      status TEXT NOT NULL, summary TEXT NOT NULL DEFAULT '',
      undo TEXT, result TEXT)''',
    '''CREATE TABLE kv (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL, updated_at INTEGER NOT NULL)''',
  ],
];

int get schemaVersion => migrations.length;
