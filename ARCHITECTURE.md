# Architecture: Family Management App

> **Directive:** This file is the ground truth for system design. Read it before planning features. Update it whenever modules, API contracts, schemas, or cross-component data flow change. See `CLAUDE.md` for full maintenance rules.

---

## 1. System Overview

A three-tier family management platform with role-differentiated clients, a RESTful API backend, and a PostgreSQL relational database. An LLM integration layer handles natural language ingestion in a sandboxed context.

```
┌──────────────────────────────────────────┐
│             iOS Client (SwiftUI)          │
│   Admin UI  │  Teen UI  │  Child UI       │
│  (Dashboard)│ (List)    │ (Grid)          │
└────────────────────┬─────────────────────┘
                     │ HTTPS + JWT
                     ▼
┌──────────────────────────────────────────┐
│           Backend (Node.js / Express)     │
│                                          │
│  Auth   │ Ledger │ Tasks │ Events/NLP    │
│  Module │ Module │ Module│ Module        │
└─────────┬────────┴───────┴───────────────┘
          │                        │
          ▼                        ▼
┌──────────────────┐    ┌──────────────────────┐
│   PostgreSQL      │    │  LLM APIs (external) │
│  (primary store)  │    │  OpenAI / Anthropic  │
│                  │    │  / Gemini            │
│  users           │    └──────────────────────┘
│  transactions    │          ▲
│  tasks           │          │ (sandboxed: only
│  event_drafts    │          │  event_drafts access)
└──────────────────┘
```

---

## 2. Component Architecture

### 2.1 iOS Client

**Pattern:** Strict MVVM. Views have zero business logic.

```
ios-client/FamilyApp/
├── FamilyAppApp.swift          # App entry point. Injects SessionManager.
├── Models/                     # Plain data structs matching API JSON contracts
│   ├── User.swift              # id, email, displayName, role: UserRole
│   ├── Transaction.swift       # id, userId, amount, type, description, referenceId, createdAt
│   ├── Task.swift              # id, assigneeId, title, rewardAmount, status: TaskStatus
│   ├── EventDraft.swift        # id, rawText, parsedData, status, createdAt
│   ├── FamilyMember.swift      # id, email, displayName, role, dateOfBirth, createdAt
│   └── BalanceRequest.swift    # id, userId, amount, type, reason, status (pending/approved/rejected), displayName
├── ViewModels/                 # ObservableObject classes. All business logic lives here.
│   ├── LoginViewModel.swift
│   ├── LedgerViewModel.swift
│   ├── TaskListViewModel.swift
│   ├── EventDraftViewModel.swift
│   ├── FamilyMembersViewModel.swift
│   └── CreateTaskViewModel.swift
├── Views/
│   ├── RootRouterView.swift    # Role-based routing hub (reads SessionManager.currentUser.role)
│   ├── LoginView.swift
│   ├── Admin/
│   │   ├── AdminDashboardView.swift  — TabView shell (Today/Tasks/Money/Family tabs)
│   │   ├── AdminTodayView.swift      — Today tab: tasks grouped by kid, pending review section; swipe-to-edit/delete, long-press context menu (Edit/Duplicate/Delete)
│   │   ├── AdminAllTasksView.swift   — Tasks tab: all tasks grouped by status (Draft/Assigned/Pending Review/Completed); swipe-to-edit/delete, context menu (Edit/Duplicate/Delete)
│   │   ├── AdminMoneyView.swift      — Money tab: all-kids ILS balance list; tap kid → credit/debit keypad sheet; pending requests section (approve/reject)
│   │   ├── AdminFamilyView.swift     — Family tab: members list + event drafts
│   │   ├── StatusBadge.swift         — Reusable status chip (Draft/To Do/Review/Done)
│   │   ├── CreateTaskView.swift      — Sheet form: create task with schedule + verification
│   │   ├── LedgerSectionView.swift   # Rapid-entry deduction keypad
│   │   ├── AdminTaskInboxView.swift  # Swipe-to-approve pending tasks
│   │   ├── EventDraftReviewView.swift
│   │   ├── FamilyMembersView.swift   # List members + add button
│   │   └── AddMemberView.swift       # Sheet form to create teen/child account
│   ├── BalanceRequestView.swift  # Shared sheet: kids submit balance adjustment request (amount, type, reason)
│   ├── Teen/
│   │   ├── TeenListView.swift
│   │   ├── TeenLedgerView.swift      # ILS balance, transaction history, "Request adjustment" button
│   │   └── TeenTaskListView.swift    # One-tap "Mark Done"
│   └── Child/
│       ├── ChildGridView.swift       # TabView: tasks + My Money tab (ILS balance + "Ask for Money" button)
│       └── ChildTaskGridView.swift   # Large icon grid, single tap target
├── Services/                   # Network layer. No business logic.
│   ├── AuthService.swift
│   ├── LedgerService.swift
│   ├── TaskService.swift
│   ├── EventService.swift
│   ├── FamilyMemberService.swift  # GET /auth/users + POST /auth/register wrapper
│   ├── NotificationService.swift  # UNUserNotificationCenter wrapper; schedules/cancels local notifications
│   ├── SessionManager.swift    # ObservableObject: stores User + JWT token
│   └── KeychainHelper.swift    # Secure JWT storage
└── Utilities/
```

**Role Routing (RootRouterView):**
```
SessionManager.currentUser.role
  nil        → LoginView
  .admin     → AdminDashboardView
  .teen      → TeenListView
  .child     → ChildGridView
```

**iOS Share Extension:** `FamilyAppShare/` target. Accepts text input (e.g., selected text from WhatsApp). Posts to `POST /events/parse`. Shares JWT with main app via App Group.

---

### 2.2 Backend

**Pattern:** Modular Express routes. Each feature domain is an isolated router file.

```
backend/src/
├── index.js                    # Express app setup, middleware, route mounting
├── config/
│   └── database.js             # pg.Pool instance (reads DATABASE_URL)
├── utils/
│   └── db.js                   # query(text, params) helper
├── middleware/
│   └── auth.js                 # authenticate (JWT verify), authorize(...roles)
├── routes/
│   ├── auth.js                 # /auth/*
│   ├── ledger.js               # /ledger/*
│   ├── tasks.js                # /tasks/*
│   └── events.js               # /events/*
├── services/
│   ├── taskStateMachine.js     # validateTransition(current, next, role)
│   └── llmRouter.js            # parseMessage(rawText, provider?) — sandboxed
├── schemas/
│   └── eventDraft.json         # JSON Schema for LLM output validation (ajv)
└── docs/
    └── llm-structured-output-research.md
```

**Middleware stack (per request):**
```
CORS → JSON body parser → authenticate (protected routes) → authorize(role) → handler
```

---

### 2.3 Database

**Engine:** PostgreSQL 15+. All migrations live in `database/migrations/` and are applied in filename order via `database/run_migrations.sh`.

```
database/
├── migrations/
│   ├── 001_create_extensions.sql       # uuid-ossp
│   ├── 002_create_users_table.sql
│   ├── 003_create_transactions_table.sql
│   ├── 004_create_tasks_table.sql
│   ├── 005_create_event_drafts_table.sql
│   └── 006_add_task_scheduling.sql
├── run_migrations.sh
└── README.md
```

---

## 3. Database Schema

### users
| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK, default uuid_generate_v4() |
| email | VARCHAR(255) | UNIQUE, NOT NULL |
| password_hash | VARCHAR(255) | NOT NULL |
| display_name | VARCHAR(100) | NOT NULL |
| role | VARCHAR(20) | NOT NULL, CHECK IN ('admin','teen','child') |
| date_of_birth | DATE | nullable |
| created_at | TIMESTAMPTZ | default NOW() |
| updated_at | TIMESTAMPTZ | default NOW() |

### transactions *(append-only)*
| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK, default uuid_generate_v4() |
| user_id | UUID | FK → users.id, NOT NULL |
| amount | NUMERIC(12,2) | NOT NULL |
| type | VARCHAR(20) | CHECK IN ('credit','debit') |
| description | TEXT | nullable |
| reference_id | UUID | nullable (links to tasks.id for auto-credits) |
| created_at | TIMESTAMPTZ | default NOW() |

> **INVARIANT:** A DB-level RULE prevents UPDATE and DELETE on this table. Balance is always computed as `SUM(credit) - SUM(debit)`. To reverse, insert an offsetting row.

### tasks
| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK |
| assignee_id | UUID | FK → users.id, nullable (null while draft) |
| created_by | UUID | FK → users.id, NOT NULL |
| title | VARCHAR(200) | NOT NULL |
| description | TEXT | nullable |
| reward_amount | NUMERIC(12,2) | CHECK >= 0 |
| status | VARCHAR(20) | CHECK IN ('draft','assigned','pending_review','completed'), DEFAULT 'draft' |
| requires_photo | BOOLEAN | DEFAULT false |
| photo_url | TEXT | nullable |
| due_date | DATE | nullable |
| due_time | TIME | nullable |
| notification_minutes_before | INTEGER | nullable, default 30 |
| created_at | TIMESTAMPTZ | |
| updated_at | TIMESTAMPTZ | |

### event_drafts
| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK |
| raw_text | TEXT | NOT NULL (original message) |
| parsed_data | JSONB | NOT NULL (LLM output) |
| status | VARCHAR(20) | CHECK IN ('draft','approved','rejected'), DEFAULT 'draft' |
| created_by | UUID | FK → users.id |
| created_at | TIMESTAMPTZ | |
| updated_at | TIMESTAMPTZ | |

### balance_requests
| Column | Type | Constraints |
|--------|------|-------------|
| id | UUID | PK |
| user_id | UUID | FK → users.id, NOT NULL |
| amount | NUMERIC(12,2) | CHECK > 0, NOT NULL |
| type | VARCHAR(10) | CHECK IN ('credit','debit'), NOT NULL |
| reason | TEXT | NOT NULL |
| status | VARCHAR(20) | CHECK IN ('pending','approved','rejected'), DEFAULT 'pending' |
| reviewed_by | UUID | FK → users.id, nullable |
| created_at | TIMESTAMPTZ | |
| updated_at | TIMESTAMPTZ | |

> **Currency:** All amounts stored as-is. Display layer renders with ₪ (ILS) symbol throughout.

---

## 4. API Contracts

All protected routes require `Authorization: Bearer <JWT>`.

### Auth (`/auth`)
| Method | Path | Role | Description |
|--------|------|------|-------------|
| POST | /auth/register | public | Create user. Body: `{email, password, displayName, role, dateOfBirth}` |
| POST | /auth/login | public | Returns `{token, user}`. Token payload: `{userId, email, role}` |
| GET | /auth/users | admin | Returns `{users[]}` — full family member list ordered by createdAt. |

### Ledger (`/ledger`)
| Method | Path | Role | Description |
|--------|------|------|-------------|
| GET | /ledger/balance/:userId | any | Admin: any user. Others: own only. Returns `{userId, balance}` |
| GET | /ledger/transactions/:userId | any | Paginated (`?limit&offset`). Same RBAC as balance. |
| POST | /ledger/deduction | admin | Body: `{userId, amount, description}`. Inserts debit row. |
| POST | /ledger/credit | admin | Body: `{userId, amount, description}`. Inserts credit row. |
| POST | /ledger/request | any | Body: `{amount, type, reason}`. Creates pending balance request for the caller. |
| GET | /ledger/requests | admin | Returns all `status=pending` balance requests with user display names. |
| PATCH | /ledger/requests/:id | admin | Body: `{status: 'approved'\|'rejected'}`. Approval inserts a transaction row. |

### Tasks (`/tasks`)
| Method | Path | Role | Description |
|--------|------|------|-------------|
| POST | /tasks | admin | Create draft task. Body: `{title, rewardAmount, assigneeId?, requiresPhoto?, dueDate?, dueTime?, notificationMinutesBefore?}` |
| GET | /tasks | any | Admin: all. Others: assigned only. Optional: `?date=YYYY-MM-DD`, `?status=val1,val2`. |
| GET | /tasks/:id | any | Single task. |
| PATCH | /tasks/:id | any | Status transition OR field edit. Status validated by state machine. Editable fields: `title`, `description`, `rewardAmount`, `assigneeId`, `requiresPhoto`, `dueDate`, `dueTime`, `notificationMinutesBefore`. |
| DELETE | /tasks/:id | admin | Delete task. Returns 204. |
| POST | /tasks/:id/duplicate | admin | Copies task as new draft. Returns 201 with new task. |

### Events / NLP (`/events`)
| Method | Path | Role | Description |
|--------|------|------|-------------|
| POST | /events/parse | any | Body: `{rawText}`. Returns parsed event draft JSON. |
| GET | /events/drafts | admin | List all event drafts with `status = 'draft'`. |
| PATCH | /events/drafts/:id | admin | Body: `{status: 'approved' | 'rejected'}`. |

---

## 5. Data Flow Diagrams

### 5.1 Authentication & Role Routing
```
User taps "Sign In"
  → LoginViewModel.login()
    → AuthService.login(email, password)   [POST /auth/login]
      → Backend verifies bcrypt hash
      → Signs JWT {userId, email, role}
      → Returns {token, user}
    → SessionManager stores user + token in Keychain
  → RootRouterView reacts to SessionManager.currentUser
  → Renders role-appropriate view
```

### 5.2 Ledger Deduction (Admin)
```
Admin enters amount on keypad
  → LedgerViewModel.submitDeduction(amount, description)
    → LedgerService.submitDeduction()      [POST /ledger/deduction]
      → Backend: authorize('admin')
      → INSERT INTO transactions (type='debit', ...)
      → Returns new transaction + updated balance
    → LedgerViewModel.balance updated
  → UI reflects new balance
```

### 5.3 Task Completion → Auto-Credit
```
Teen taps "Mark Done"
  → TaskListViewModel.completeTask(id)
    → TaskService.updateTaskStatus(id, 'pending_review')  [PATCH /tasks/:id]
      → taskStateMachine.validateTransition('assigned', 'pending_review', 'teen')
      → UPDATE tasks SET status = 'pending_review'

Admin swipes to approve
  → TaskListViewModel.approveTask(id)
    → TaskService.updateTaskStatus(id, 'completed')       [PATCH /tasks/:id]
      → taskStateMachine.validateTransition('pending_review', 'completed', 'admin')
      → BEGIN TRANSACTION
          UPDATE tasks SET status = 'completed'
          INSERT INTO transactions (type='credit', amount=reward_amount, reference_id=task.id)
        COMMIT
      → Returns updated task + new transaction
```

### 5.4 NLP Ingestion Pipeline (Sandboxed)
```
User selects text in WhatsApp → taps Share → FamilyAppShare extension
  → ShareViewController sends rawText                    [POST /events/parse]
    → Backend events router
      → llmRouter.parseMessage(rawText)
          ↳ Calls LLM API (provider from env)
          ↳ Receives structured JSON response
          ↳ Validates against eventDraft.json schema (ajv)
      → INSERT INTO event_drafts (raw_text, parsed_data, status='draft')
      → Returns parsed EventDraft

Admin opens Event Draft Review UI
  → EventDraftViewModel.loadDrafts()                     [GET /events/drafts]
  → Admin approves/rejects                               [PATCH /events/drafts/:id]
```

> **SANDBOX RULE:** `llmRouter.js` has no import of and no access to `db` queries touching `transactions` or `tasks`. It only touches `event_drafts`.

---

## 6. Task State Machine

```
              [Admin]
  DRAFT ──────────────► ASSIGNED
                           │
                    [Assignee: Teen/Child]
                           │
                           ▼
                    PENDING_REVIEW ──────────────────────────────────┐
                    (requires_photo=true: photo_url must be present)  │
                           │                                          │
                    [Admin: Approve]                         [Admin: Reject]
                           │                                          │
                           ▼                                          │
                       COMPLETED                           back to ASSIGNED
                  (auto-credit triggered)
```

**Rules enforced by `taskStateMachine.js`:**
- `draft → assigned`: admin only
- `assigned → pending_review`: assignee only; if `requires_photo`, `photo_url` must be provided
- `pending_review → completed`: admin only; triggers ledger credit
- `pending_review → assigned`: admin reject path
- All other transitions: invalid (400)

---

## 7. Security Model

| Concern | Mechanism |
|---------|-----------|
| Authentication | JWT (24h expiry), `Authorization: Bearer` header |
| Role enforcement | `authorize(...roles)` middleware on every protected route |
| API key secrecy | LLM keys stored in backend `.env` only, never sent to iOS client |
| Ledger integrity | DB-level RULE blocks UPDATE/DELETE on `transactions` |
| LLM sandboxing | `llmRouter.js` imports no ledger/task modules; validated by import audit in Phase 5 |
| Prompt injection | User text treated as data via system prompt framing; LLM output validated against JSON schema before any DB write |
| HTTP hardening | `helmet` middleware (Phase 5) |
| Rate limiting | `express-rate-limit` on `/auth/*` (Phase 5) |

---

## 8. Module Dependency Map

```
index.js
  ├── middleware/auth.js
  │     └── config/database.js → utils/db.js
  ├── routes/auth.js
  │     └── utils/db.js
  ├── routes/ledger.js
  │     ├── middleware/auth.js
  │     └── utils/db.js
  ├── routes/tasks.js
  │     ├── middleware/auth.js
  │     ├── utils/db.js
  │     └── services/taskStateMachine.js
  └── routes/events.js
        ├── middleware/auth.js
        ├── utils/db.js                  (event_drafts table ONLY)
        └── services/llmRouter.js
              └── schemas/eventDraft.json
```

> `llmRouter.js` must never appear in the dependency chain of `routes/ledger.js` or `routes/tasks.js`.

---

## 9. Environment Variables

| Variable | Used By | Description |
|----------|---------|-------------|
| `PORT` | backend | Express listen port (default 3000) |
| `DATABASE_URL` | backend | PostgreSQL connection string |
| `JWT_SECRET` | backend | Secret for signing/verifying JWTs |
| `LLM_PROVIDER` | llmRouter | `openai` \| `anthropic` \| `gemini` |
| `OPENAI_API_KEY` | llmRouter | Only present on backend |
| `ANTHROPIC_API_KEY` | llmRouter | Only present on backend |
| `GEMINI_API_KEY` | llmRouter | Only present on backend |

---

## 10. Change Log

| Date | Change | Triggered By |
|------|--------|--------------|
| 2026-03-17 | Initial architecture document created | Phase 0 setup complete |
| 2026-03-18 | Added Family Members UI: GET /auth/users endpoint, FamilyMember model, FamilyMemberService, FamilyMembersViewModel, FamilyMembersView, AddMemberView | Family setup feature |
| 2026-03-18 | Phase 7: Added task scheduling fields (due_date, due_time, notification_minutes_before), CreateTaskView, AdminDashboardView redesigned as TabView (Today/Money/Family), StatusBadge, AdminTodayView grouped by kid, teen/child views show all task statuses | Phase 7 UX Overhaul |
| 2026-03-18 | Phase 8: Extended PATCH /tasks/:id to edit title/description/rewardAmount/requiresPhoto without status. Added DELETE /tasks/:id and POST /tasks/:id/duplicate (admin only). Added TaskService.updateTask/deleteTask/duplicateTask. CreateTaskViewModel/View extended for edit mode. AdminTodayView context menu (Edit/Duplicate/Delete). New NotificationService with rescheduleAll/cancel/schedule hooked into TaskListViewModel. Permission request at app launch. | Phase 8 Task CRUD + Notifications |
| 2026-03-18 | Added AdminAllTasksView as new "Tasks" tab in AdminDashboardView — lists all tasks grouped by status with swipe-to-edit/delete and context menu (Edit/Duplicate/Delete). Added swipe actions (leading: Edit, trailing: Delete) to TaskStatusRowView in AdminTodayView for discoverability. Added TaskStatus.displayName computed property. | Task management FE |
| 2026-03-18 | Money management overhaul: currency changed to ILS (₪) throughout. Added balance_requests table + 4 new ledger endpoints (POST /credit, POST /request, GET /requests, PATCH /requests/:id). AdminMoneyView redesigned — shows all kids' balances, per-kid credit/debit keypad sheet, pending requests with approve/reject. BalanceRequest model + BalanceRequestView (shared kid request form). TeenLedgerView updated with ILS + request button. ChildGridView extended with My Money tab (balance display + "Ask for Money"). LedgerViewModel extended with kidBalances, pendingRequests, approveRequest, rejectRequest, submitRequest, submitCredit. | Money management redesign |
