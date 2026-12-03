# TaskFlow

A task manager mobile app built with **Flutter** and **Dart**. Users create an
account, sign in, and manage their own to-do list with priorities, due dates
and progress statistics. Accounts and tasks are stored in a local **SQLite
database** on the device, so everything survives an app restart.

## Screenshots

| Sign In | Sign Up | Tasks |
| :---: | :---: | :---: |
| <img src="screenshots/sign_in.png" width="230"> | <img src="screenshots/sign_up.png" width="230"> | <img src="screenshots/tasks.png" width="230"> |
| **Task Editor** | **Profile** | **Dark mode** |
| <img src="screenshots/task_editor.png" width="230"> | <img src="screenshots/profile.png" width="230"> | <img src="screenshots/tasks_dark.png" width="230"> |

## Pages

**Authentication**

- **Sign In**: email and password, with validation and an error message for wrong credentials.
- **Sign Up**: name, email, password and password confirmation.

**App pages (3, not counting sign in and sign up)**

1. **Tasks** (`lib/screens/tasks_screen.dart`): a greeting with a progress card,
   All / Active / Done filters, and the task list. Tick a task to complete it,
   tap it to edit it, or swipe it left to delete it (with Undo).
2. **Task Editor** (`lib/screens/task_editor_screen.dart`): create a new task
   or edit an existing one: title, notes, priority (Low / Medium / High), due
   date (date picker), completed switch, and delete.
3. **Profile** (`lib/screens/profile_screen.dart`): avatar with initials, name,
   email, member-since date, statistics (total, active, completed, overdue),
   completion rate, clear completed tasks, about, and sign out.

The Tasks and Profile pages are switched with a bottom navigation bar; the Task
Editor opens on top of the Tasks page.

## Features

- Sign up, sign in, and sign out, with form validation.
- Local SQLite database with `users` and `tasks` tables (see [Database](#database)).
- You stay signed in after closing the app.
- Each account has its own task list.
- Passwords are never stored as plain text: each one is saved as a salted
  SHA-256 hash.
- Tasks are sorted automatically: open tasks first, then by due date, then by
  priority.
- Overdue tasks are highlighted; due dates read as "Today", "Tomorrow", etc.
- Material 3 design with light and dark themes that follow the system setting.

## Tech stack

| | |
| --- | --- |
| Language | Dart 3.14 |
| Framework | Flutter 3.50 (Material 3 via the `material_ui` package) |
| State management | `ChangeNotifier` + `ListenableBuilder` (built into Flutter) |
| Database | SQLite via [`sqflite`](https://pub.dev/packages/sqflite) |
| Session ("stay signed in") | [`shared_preferences`](https://pub.dev/packages/shared_preferences) |
| Password hashing | [`crypto`](https://pub.dev/packages/crypto) |
| Testing | `flutter_test` + [`sqflite_common_ffi`](https://pub.dev/packages/sqflite_common_ffi) (real SQLite in tests) |

## Database

The app uses a local **SQLite** database (`taskflow.db`), created
automatically on first launch by `lib/data/app_database.dart`.

```sql
CREATE TABLE users (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  name          TEXT    NOT NULL,
  email         TEXT    NOT NULL UNIQUE,
  password_hash TEXT    NOT NULL,   -- salted SHA-256, never the plain password
  salt          TEXT    NOT NULL,
  created_at    TEXT    NOT NULL
);

CREATE TABLE tasks (
  id         TEXT    PRIMARY KEY,
  user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title      TEXT    NOT NULL,
  notes      TEXT    NOT NULL DEFAULT '',
  priority   TEXT    NOT NULL,      -- 'low' | 'medium' | 'high'
  due_date   TEXT,                  -- ISO-8601 date, or NULL
  is_done    INTEGER NOT NULL DEFAULT 0,
  created_at TEXT    NOT NULL
);
```

- **One-to-many relationship:** each user has many tasks, linked by
  `tasks.user_id` (foreign key, enforced with `PRAGMA foreign_keys = ON`).
- **Unique emails** are enforced by the database (`UNIQUE` constraint).
- **CRUD:** create/update (`INSERT OR REPLACE`), read (`SELECT ... WHERE
  user_id = ?`), delete one task, and delete all completed tasks.
- All queries use `?` placeholders, so user input is never pasted into SQL.

The id of the signed-in user is kept separately in `shared_preferences`, a
small key-value store that suits a single setting like this.

## Getting started

Requirements: Flutter **3.47 or newer** (check with `flutter --version`), plus
an Android emulator, an iOS simulator, or a physical device.

```bash
flutter pub get      # install dependencies
flutter run          # run on a connected device or emulator
flutter test         # run the unit and widget tests
```

To build an Android APK: `flutter build apk --release`. The file is written to
`build/app/outputs/flutter-apk/app-release.apk`.

## Project structure

```
lib/
├── main.dart                   # Entry point: loads storage, starts the app
├── app.dart                    # MaterialApp + AuthGate (signed in vs. signed out)
├── theme.dart                  # Light/dark themes and priority colors
├── data/
│   └── app_database.dart       # SQLite database: schema + all queries
├── models/
│   ├── app_user.dart           # User model (users table)
│   └── task.dart               # Task model + TaskPriority (tasks table)
├── services/
│   ├── auth_service.dart       # Sign up / sign in / sign out, session
│   └── task_store.dart         # Per-user task list, filters, statistics
├── screens/
│   ├── sign_in_screen.dart     # Auth page
│   ├── sign_up_screen.dart     # Auth page
│   ├── home_shell.dart         # Bottom navigation (Tasks / Profile)
│   ├── tasks_screen.dart       # Page 1
│   ├── task_editor_screen.dart # Page 2
│   └── profile_screen.dart     # Page 3
├── widgets/                    # Reusable widgets (task tile, password field, ...)
└── utils/                      # Form validators, date formatting
test/
├── data/                       # Tests for the SQLite database layer
├── services/                   # Unit tests for AuthService and TaskStore
├── helpers/                    # In-memory test database
└── app_flow_test.dart          # Widget tests for the full user journey
```

## How it works

- The app has three layers: **data** (`AppDatabase` runs the SQL),
  **services** (`AuthService`, `TaskStore`: app logic), and **screens** (UI).
- `AuthService` and `TaskStore` extend `ChangeNotifier`. Screens rebuild with
  `ListenableBuilder` whenever they change.
- `TaskStore` updates its in-memory list first, so the screen reacts
  instantly, then writes the change to the database.
- `AuthGate` (in `app.dart`) shows the Sign In page while signed out and the
  home screen while signed in, so signing in, signing up, and signing out
  switch pages automatically.
- The Task Editor returns its result (`TaskSaved` or `TaskDeleted`) through
  `Navigator.pop`, and the Tasks page applies it to the store.

> **Why a local database instead of Firebase?** It works offline and needs no
> account or setup, so the project runs as soon as it is cloned. Because all
> data access goes through `AppDatabase`, `AuthService` and `TaskStore`,
> switching to Firebase (Firebase Authentication + Cloud Firestore) would only
> change those classes, not the screens.
