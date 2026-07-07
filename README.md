# ProductTracker

A focus session tracker for iOS built with SwiftUI, Firebase Auth, and Cloud Firestore.

Track pomodoro and open-ended work sessions, manage tasks in real time, review history, and analyze focus patterns — all synced per user under `users/{uid}`.

---

## Architecture

```
ProductTracker/
├── Models/
│   ├── Models.swift              # UI domain models (WorkSession, SessionTask, …)
│   └── FirestoreModels.swift     # Codable Firestore documents + mapping helpers
├── Services/
│   ├── AuthService.swift         # Firebase Authentication
│   └── FirestoreService.swift    # Firestore CRUD + listeners
├── ViewModels/
│   ├── AuthViewModel.swift       # Auth state, sign in/up/out
│   └── SessionViewModel.swift    # Sessions, timer, analytics, categories
├── Views/
│   ├── Auth/AuthView.swift       # Sign in / sign up
│   ├── RootView.swift            # Auth gate → main app
│   ├── ContentView.swift         # Tab navigation
│   ├── Dashboard/ …              # Home, streak, start session
│   ├── Session/ …                # Setup, active timer, summary
│   ├── History/ …                # Grouped session list
│   ├── Analytics/ …              # Stats and charts
│   ├── Profile/ …                # User profile and settings
│   └── Notifications/ …          # Activity feed
├── Utilities/
│   ├── StreakCalculator.swift
│   ├── AppearanceManager.swift
│   └── Theme.swift
└── firestore.rules               # Security rules (deploy separately)
```

**MVVM flow:** Views observe `@Observable` view models. View models call services. Services talk to Firebase. Firestore listeners push data back into `SessionViewModel`.

---

## User Flow

### 1. High-level navigation

```mermaid
flowchart TB
    subgraph App["App Launch"]
        A[ProductTrackerApp] --> B[RootView]
    end

    B -->|not signed in| AUTH[AuthView]
    B -->|signed in| CV[ContentView — TabView]

    CV --> T0[Home / Dashboard]
    CV --> T1[History]
    CV --> T2[Analytics]

    T0 --> P[Profile Sheet]
    T0 --> N[Notifications Sheet]
    T0 --> S[Session Setup Sheet]
    S --> AS[Active Session — Full Screen]
    AS --> SUM[Session Summary]
    SUM --> T0

    T1 --> D[Session Detail Popup]
```

| Step | Screen | Action |
|------|--------|--------|
| Launch | `RootView` | Firebase Auth gate — sign in or sign up |
| Signed in | `ContentView` | Three-tab shell (Home, History, Analytics) |
| Home | `DashboardView` | Streak, start session, recent sessions, profile, notifications |
| Setup | `SessionSetupSheet` | Configure name, category, mode, goal, tasks |
| Live | `ActiveSessionView` | Full-screen timer + task checklist |
| Wrap-up | Summary in `ActiveSessionView` | Notes → Save & Done → Firestore batch write |
| Review | `HistoryView` / `AnalyticsView` | Past sessions and aggregated stats |

### 2. Core session lifecycle (primary behavior)

```mermaid
sequenceDiagram
    actor User
    participant Home as Dashboard
    participant Setup as SessionSetupSheet
    participant Active as ActiveSessionView
    participant VM as SessionViewModel
    participant FS as FirestoreService
    participant History as History / Analytics

    User->>Home: Tap "Start Session"
    Home->>Setup: Present sheet
    User->>Setup: Name, category, mode, goal, tasks
    User->>Setup: Tap "Start"
    Setup->>VM: startSession(WorkSession)
    VM->>FS: saveActiveSession (checkpoint)
    VM->>Active: Full-screen cover (isSessionActive)

    loop During session
        User->>Active: Pause / Resume
        User->>Active: Toggle tasks, add tasks
        VM->>FS: saveActiveSession (every 30s + on pause)
        Note over Active,VM: Pomodoro/Custom: interval timer<br/>Open: elapsed timer only
    end

    User->>Active: Tap "End Session"
    Active->>Active: Show summary (duration, pomodoros, tasks)
    User->>Active: Add reflection notes
    User->>Active: Tap "Save & Done"
    Active->>VM: endSession(notes)
    VM->>FS: Batch: session + user stats + delete activeSession + notification
    VM->>Home: Dismiss full-screen cover
    History->>FS: Real-time listener updates sessions
```

**Write lifecycle (MVP):** Sessions are persisted to Firestore only on **Save & Done** (status `completed`). Timer state is checkpointed to `activeSession/current` during an active session for crash/resume support.

**End-session batch (atomic):**
1. `set` `users/{uid}/sessions/{sessionId}`
2. `update` `users/{uid}` stats (streak, totals, `lastSessionDate`)
3. `delete` `users/{uid}/activeSession/current`
4. `add` optional notification (`sessionCompleted`, `goalHit`)

Streak calculation uses the **device calendar** via `StreakCalculator` (consecutive calendar days with at least one completed session).

### 3. Tab-by-tab behavior

| Screen | Purpose | Key actions |
|--------|---------|-------------|
| **Auth** | Gate | Email/password sign in and sign up; creates `users/{uid}` on first sign-up |
| **Home (Dashboard)** | Daily hub | View streak (from user stats), start session, see 3 most recent sessions, open profile/notifications |
| **Session Setup** | Configure before starting | Session name, category (built-in or custom), mode, optional focus goal, optional tasks; add/remove categories |
| **Active Session** | Live tracking | Timer (pomodoro intervals or elapsed), pause/resume, task checklist, end → summary |
| **Session Summary** | Wrap-up | Review stats, write reflection notes, save to Firestore |
| **History** | Past sessions | Grouped by day (by `endTime`), filter by category, tap row → detail popup |
| **Analytics** | Insights | Stats by range (All Time / Today / This Week), weekly bar chart, category breakdown — computed client-side from session listener data |
| **Profile** | User & settings | Live stats, dark mode (synced to Firestore preferences), log out |
| **Notifications** | Activity feed | Real-time listener; session completed, daily goal hit; tap to mark read |

### 4. Session modes

```mermaid
flowchart LR
    subgraph Modes
        P[Pomodoro<br/>25-min intervals]
        C[Custom<br/>User-set interval]
        O[Open<br/>Free elapsed time]
    end

    P --> T1[Work → Short Break → Work<br/>Long break every 4 pomodoros]
    C --> T2[Custom interval → Break → Repeat]
    O --> T3[Simple elapsed timer]
```

| Mode | Timer behavior | Settings source |
|------|----------------|-----------------|
| **Pomodoro** | 25/5/15 min cycles (configurable in user preferences) | `preferences.pomodoroWorkMinutes`, etc. |
| **Custom** | User-defined focus interval, then break | `customIntervalMinutes` on session |
| **Open** | Elapsed time only; optional focus goal progress bar | `plannedDurationMinutes` optional |

---

## Firestore Database Design

### 1. Collection structure

```mermaid
erDiagram
    USERS ||--o{ SESSIONS : has
    USERS ||--o{ CUSTOM_CATEGORIES : has
    USERS ||--o{ NOTIFICATIONS : has
    USERS ||--o| ACTIVE_SESSION : has
    SESSIONS ||--o{ TASKS : "embedded array"

    USERS {
        string uid PK
        string displayName
        string email
        string photoURL
        timestamp createdAt
        object stats
        object preferences
    }

    USERS_STATS {
        int currentStreak
        int longestStreak
        int totalSessions
        int totalFocusMinutes
        timestamp lastSessionDate
    }

    USERS_PREFERENCES {
        array hiddenBuiltInCategories
        int pomodoroWorkMinutes
        int pomodoroBreakMinutes
        int pomodoroLongBreakMinutes
        int pomodorosUntilLongBreak
        bool darkMode
        int dailyFocusGoalMinutes
    }

    SESSIONS {
        string sessionId PK
        string name
        object category
        string mode
        int customIntervalMinutes
        int plannedDurationMinutes
        timestamp startTime
        timestamp endTime
        int durationMinutes
        int pomodorosCompleted
        string status
        string notes
        array tasks
        timestamp createdAt
        timestamp updatedAt
    }

    CUSTOM_CATEGORIES {
        string categoryId PK
        string name
        string colorHex
        string icon
        timestamp createdAt
    }

    ACTIVE_SESSION {
        object session
        int elapsedSeconds
        string pomodoroPhase
        int pomodoroSecondsRemaining
        int pomodorosCompletedThisCycle
        bool isPaused
        int activeWorkMinutes
        timestamp lastTickAt
    }

    NOTIFICATIONS {
        string notificationId PK
        string type
        string title
        string subtitle
        string icon
        string iconColorHex
        bool read
        string relatedSessionId
        timestamp createdAt
    }
```

**Design principles:**
- All user data scoped under `users/{uid}` — one-line security rules.
- **Embedded tasks** — always read/written with the parent session; matches `WorkSession.tasks`.
- **Category snapshot on session** — custom display name, color, and icon copied at session creation so history survives category deletion.
- **Denormalized stats on user doc** — Dashboard streak and Profile totals without scanning all sessions.
- **Analytics computed client-side** at personal-app scale; no separate analytics collection for MVP.

### 2. Document paths

```
users/{uid}                                    → User profile + stats + preferences
users/{uid}/sessions/{sessionId}               → Completed sessions
users/{uid}/customCategories/{categoryId}      → User-created categories
users/{uid}/notifications/{notificationId}   → In-app notification feed
users/{uid}/activeSession/current             → Live session checkpoint (optional resume)
```

### 3. Recommended document schemas

#### `users/{uid}`

```json
{
  "id": "firebase-auth-uid",
  "displayName": "Alex Morgan",
  "email": "alex.morgan@example.com",
  "photoURL": null,
  "createdAt": "Timestamp",
  "stats": {
    "currentStreak": 5,
    "longestStreak": 12,
    "totalSessions": 8,
    "totalFocusMinutes": 405,
    "lastSessionDate": "Timestamp"
  },
  "preferences": {
    "hiddenBuiltInCategories": ["Admin"],
    "pomodoroWorkMinutes": 25,
    "pomodoroBreakMinutes": 5,
    "pomodoroLongBreakMinutes": 15,
    "pomodorosUntilLongBreak": 4,
    "darkMode": false,
    "dailyFocusGoalMinutes": 120
  }
}
```

#### `users/{uid}/sessions/{sessionId}`

```json
{
  "id": "uuid",
  "name": "Build ProductTracker UI",
  "category": {
    "type": "custom",
    "key": "category-uuid",
    "displayName": "Marketing",
    "colorHex": "#FF6B35",
    "icon": "tag.fill"
  },
  "mode": "pomodoro",
  "customIntervalMinutes": null,
  "plannedDurationMinutes": 100,
  "startTime": "Timestamp",
  "endTime": "Timestamp",
  "durationMinutes": 60,
  "pomodorosCompleted": 2,
  "status": "completed",
  "notes": "Dashboard and setup sheet done.",
  "tasks": [
    { "id": "uuid", "title": "Dashboard layout", "completed": true, "completedAt": "Timestamp" }
  ],
  "createdAt": "Timestamp",
  "updatedAt": "Timestamp"
}
```

Built-in categories use `"type": "builtin"`, `"key": "Development"` (enum raw value); display fields are optional.

`status`: `"inProgress"` | `"completed"` | `"abandoned"`

#### `users/{uid}/customCategories/{categoryId}`

```json
{
  "id": "uuid",
  "name": "Marketing",
  "colorHex": "#FF6B35",
  "icon": "tag.fill",
  "createdAt": "Timestamp"
}
```

#### `users/{uid}/activeSession/current`

```json
{
  "session": { "...SessionDocument fields..." },
  "elapsedSeconds": 1847,
  "pomodoroPhase": "work",
  "pomodoroSecondsRemaining": 892,
  "pomodorosCompletedThisCycle": 1,
  "isPaused": false,
  "activeWorkMinutes": 25,
  "lastTickAt": "Timestamp"
}
```

#### `users/{uid}/notifications/{notificationId}`

```json
{
  "id": "uuid",
  "type": "sessionCompleted",
  "title": "Session completed",
  "subtitle": "\"Build UI\" — 1h logged.",
  "icon": "checkmark.circle.fill",
  "iconColorHex": "#5856D6",
  "read": false,
  "relatedSessionId": "session-uuid",
  "createdAt": "Timestamp"
}
```

Notification `type` values: `sessionCompleted`, `goalHit`, `streak`, `weeklySummary`, `feature`

### 4. Data flow: app ↔ Firestore

```mermaid
flowchart TB
    subgraph Client["iOS App"]
        AV[AuthViewModel]
        SV[SessionViewModel]
        AS[AuthService]
        FS[FirestoreService]
        AV --> AS
        SV --> FS
    end

    subgraph Firestore
        U[users/{uid}]
        S[sessions/{sessionId}]
        C[customCategories/{categoryId}]
        N[notifications/{id}]
        AC[activeSession/current]
    end

    AS -->|onAuth| U
    FS -->|listen| S
    FS -->|listen| C
    FS -->|listen| N
    SV -->|startSession| AC
    SV -->|endSession batch| S
    SV -->|endSession batch| U
    SV -->|endSession| AC
```

| App action | Firestore operation |
|------------|---------------------|
| Sign up | Firebase Auth create user + `set` `users/{uid}` |
| Sign in | Auth state listener → load profile |
| Add custom category | `set` `customCategories/{categoryId}` |
| Hide built-in category | `update` `users/{uid}.preferences.hiddenBuiltInCategories` |
| Start session | `set` `activeSession/current` |
| Pause / task toggle | `set` `activeSession/current` (checkpoint) |
| End session | Batch: `set` session, `update` stats, `delete` activeSession, optional `set` notification |
| Load history | Listener on `sessions` ordered by `endTime` desc |
| Load analytics | Same session listener; aggregate in `SessionViewModel` |
| Toggle dark mode | `update` `users/{uid}.preferences.darkMode` |
| Mark notification read | `update` `notifications/{id}.read` |

### 5. Indexes to create

Firestore will prompt for composite indexes on first query. Create these proactively:

| Collection | Fields | Use |
|------------|--------|-----|
| `users/{uid}/sessions` | `endTime` DESC | History list (newest first) |
| `users/{uid}/sessions` | `endTime` ASC | Weekly chart / date-range analytics |
| `users/{uid}/notifications` | `createdAt` DESC | Notification feed |

Optional (if filtering History by category server-side later):

| Collection | Fields |
|------------|--------|
| `users/{uid}/sessions` | `category.displayName` ASC, `endTime` DESC |

### 6. Security rules

See [`firestore.rules`](firestore.rules) — owner-only access with field validation:

| Path | Rules |
|------|--------|
| `users/{uid}` | Owner read/write; validated profile, stats, preferences on create/update; `email` and `createdAt` immutable after create |
| `sessions/{sessionId}` | Owner only; schema validation (mode, status, category snapshot, bounded durations); `startTime`/`createdAt` immutable on update |
| `customCategories/{categoryId}` | Owner only; doc `id` must match path id |
| `notifications/{id}` | Owner create/read/delete; **updates limited to marking `read: true`** |
| `activeSession/current` | Owner only; doc id must be `current`; embedded session must be `inProgress` |
| Everything else | Denied |

Deploy from the project root:

```bash
firebase login
firebase use progresstrack-b378a   # your Firebase project id
firebase deploy --only firestore:rules
```

Or deploy rules and indexes together:

```bash
firebase deploy --only firestore
```

---

## Design notes aligned with the current app

1. **Auth gate first** — `RootView` shows `AuthView` until Firebase Auth succeeds; Profile log out returns to auth.

2. **No global sessions collection** — everything is user-scoped for privacy and simple rules.

3. **Built-in vs custom categories** — enum categories (`Development`, `Design`, …) live in app code; Firestore stores custom categories and `hiddenBuiltInCategories` preference.

4. **Category snapshot on sessions** — when a custom category is selected, `displayName`, `colorHex`, and `icon` are copied onto the session document so History/Analytics remain correct after category deletion.

5. **Analytics stay client-side** — `weeklyMinutes`, `categoryBreakdown`, and range filters in `SessionViewModel` mirror the original in-memory implementation; no `stats/daily` subcollection until scale requires it.

6. **Streak on user doc** — `stats.currentStreak` updated atomically when a session completes; uses local calendar day boundaries.

7. **Notifications** — generated client-side on session complete and daily goal hit; can migrate to Cloud Functions later for streak milestones and weekly summaries.

8. **Active session checkpoint** — `activeSession/current` enables resume after app kill; deleted on successful save.

9. **Preferences embedded on user doc** — pomodoro timings, dark mode, daily goal, and hidden categories in one document; sufficient for MVP without a separate settings subcollection.

10. **SwiftUI Observation MVVM** — `@Observable` view models injected via `.environment()`; views remain declarative and testable against service boundaries.

---

## Setup

1. Add your Firebase iOS app and place `GoogleService-Info.plist` in `ProductTracker/`.
2. Enable **Email/Password** auth in Firebase Console.
3. Create a Firestore database.
4. Deploy rules: `firebase deploy --only firestore:rules`
5. Open `ProductTracker.xcodeproj` in Xcode (Firebase SDK via SPM is already configured).
6. Build and run on simulator or device.

---

## Future enhancements

- Cloud Functions for streak milestones, weekly summary notifications
- `users/{uid}/stats/daily/{yyyy-mm-dd}` pre-aggregation if session volume grows
- Apple Sign In
- Focus Preferences and Notification Settings screens (Profile placeholders today)
- Server-side `abandoned` session cleanup for stale `inProgress` writes
