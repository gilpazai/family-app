# Family Management App -- Project Plan

**Total Steps:** 68 | **Phases:** 8
**Status Key:** `[ ]` Pending | `[~]` In Progress | `[x]` Done

---

## Phase 0: Environment Setup

### [x] 0.1 -- Create Root Directory Structure
**Description:** Create `ios-client/`, `backend/`, `database/` (with `schemas/`, `migrations/` subdirs).
**Deliverables:**
- `ios-client/` directory
- `backend/` directory
- `database/` directory with `schemas/` and `migrations/` subdirectories
**Verification:** `ls -d ios-client backend database` succeeds.

---

### [x] 0.2 -- Initialize Backend Node.js Project
**Description:** `npm init -y` inside `backend/`. Install core deps (express, pg, jsonwebtoken, dotenv, cors) and dev deps (jest, supertest, nodemon). Create `backend/src/index.js` with Express health endpoint (`GET /health`). Add npm scripts: start, dev, test.
**Deliverables:**
- `backend/package.json` with all dependencies
- `backend/src/index.js` with health endpoint
- `backend/.env.example` documenting `PORT`, `DATABASE_URL`, `JWT_SECRET`
- `backend/.gitignore` excluding `node_modules/`, `.env`
**Verification:** `npm start` starts server; `curl localhost:3000/health` returns `{"status":"ok"}`. `npm test` exits cleanly.

---

### [x] 0.3 -- Initialize iOS Xcode Project
**Description:** Create SwiftUI project `FamilyApp` inside `ios-client/` with MVVM folder structure: `Models/`, `Views/`, `ViewModels/`, `Services/`, `Utilities/`. Deployment target iOS 17.0.
**Deliverables:**
- `ios-client/FamilyApp.xcodeproj`
- MVVM folder structure in place
- App builds and displays "Family App" placeholder
**Verification:** `xcodebuild build` succeeds. Simulator shows "Family App" text.

---

### [x] 0.4 -- Initialize PostgreSQL Schema Infrastructure
**Description:** Create `database/migrations/001_create_extensions.sql` (enable uuid-ossp). Write `database/run_migrations.sh` to apply `.sql` files in order. Document local PostgreSQL setup in `database/README.md`.
**Deliverables:**
- `database/migrations/001_create_extensions.sql`
- `database/run_migrations.sh` (executable)
- `database/README.md` with setup instructions
**Verification:** `./run_migrations.sh` succeeds against local PostgreSQL. `uuid-ossp` extension enabled.

---

### [x] 0.5 -- Initialize Git Repository
**Description:** `git init` at project root. Add `.gitignore` covering Node, iOS, env, and OS files. Stage all Phase 0 files and create initial commit.
**Deliverables:**
- `.git/` directory at project root
- `.gitignore` with comprehensive rules
- Initial commit
**Verification:** `git log --oneline` shows one commit. `git status` is clean.

---

## Phase 1: Identity & Access Management

### [x] 1.1 -- PostgreSQL Users Table Schema
**Description:** Migration `002_create_users_table.sql`. Columns: id (UUID PK), email (UNIQUE), password_hash, display_name, role (CHECK: admin/teen/child), date_of_birth, created_at, updated_at. Index on email.
**Deliverables:**
- `database/migrations/002_create_users_table.sql`
**Verification:** `\d users` shows correct columns/constraints. `role = 'invalid'` insert fails.

---

### [x] 1.2 -- Backend Database Connection Module
**Description:** Create `backend/src/config/database.js` (pg.Pool from DATABASE_URL) and `backend/src/utils/db.js` (query helper).
**Deliverables:**
- `backend/src/config/database.js`
- `backend/src/utils/db.js`
**Verification:** Test `query('SELECT 1 AS result')` returns `rows[0].result === 1`.

---

### [x] 1.3 -- Backend User Registration Endpoint
**Description:** `POST /auth/register` in `backend/src/routes/auth.js`. Accept email, password, displayName, role, dateOfBirth. Hash password with bcryptjs. Insert into users. Return 201. Validate role (400 on invalid). Reject duplicate email (409).
**Deliverables:**
- `backend/src/routes/auth.js` with register endpoint
- `bcryptjs` dependency added
- Route mounted at `/auth` in `index.js`
**Verification:** Register returns 201. Duplicate email returns 409. Invalid role returns 400.

---

### [x] 1.4 -- Backend Login Endpoint with JWT
**Description:** `POST /auth/login` in `auth.js`. Verify email/password, sign JWT with {userId, email, role}, 24h expiry. Return token + user object. 401 on bad credentials.
**Deliverables:**
- Login endpoint in `backend/src/routes/auth.js`
**Verification:** Login returns JWT. Decoded JWT contains userId, email, role. Wrong password returns 401.

---

### [x] 1.5 -- Backend JWT Auth Middleware
**Description:** `backend/src/middleware/auth.js` exporting `authenticate` (verify Bearer token, attach req.user) and `authorize(...roles)` (check role, 403 if unauthorized).
**Deliverables:**
- `backend/src/middleware/auth.js`
**Verification:** Valid token passes. Expired/missing token returns 401. Wrong role returns 403.

---

### [x] 1.6 -- Backend Auth Unit Tests
**Description:** `backend/src/__tests__/auth.routes.test.js` with jest/supertest. Tests: register success, duplicate email (409), invalid role (400), login success, login fail (401), JWT contains correct role.
**Deliverables:**
- `backend/src/__tests__/auth.routes.test.js` with 6+ tests
**Verification:** `npm test -- auth.routes` passes all tests.

---

### [x] 1.7 -- iOS AuthService and Token Storage
**Description:** `Services/AuthService.swift` with async `login(email:password:)`. `Services/KeychainHelper.swift` for JWT storage. `Models/User.swift` with `UserRole` enum (.admin, .teen, .child).
**Deliverables:**
- `Services/AuthService.swift`
- `Services/KeychainHelper.swift`
- `Models/User.swift`
**Verification:** Build succeeds. Mock test confirms AuthService parses JWT response correctly.

---

### [x] 1.8 -- iOS LoginView and LoginViewModel
**Description:** `Views/LoginView.swift` with email/password fields and sign-in button. `ViewModels/LoginViewModel.swift` (ObservableObject) with email, password, isLoading, errorMessage. `Services/SessionManager.swift` holding current User and token.
**Deliverables:**
- `Views/LoginView.swift`
- `ViewModels/LoginViewModel.swift`
- `Services/SessionManager.swift`
**Verification:** Build succeeds. Xcode Preview shows login form.

---

### [x] 1.9 -- iOS RootRouterView
**Description:** `Views/RootRouterView.swift` reading SessionManager.currentUser.role. Routes: .admin -> AdminDashboardView, .teen -> TeenListView, .child -> ChildGridView, nil -> LoginView. Create placeholder stubs for each role view in `Views/Admin/`, `Views/Teen/`, `Views/Child/`.
**Deliverables:**
- `Views/RootRouterView.swift`
- `Views/Admin/AdminDashboardView.swift` (placeholder)
- `Views/Teen/TeenListView.swift` (placeholder)
- `Views/Child/ChildGridView.swift` (placeholder)
- `FamilyAppApp.swift` updated to use RootRouterView
**Verification:** Build succeeds. Setting each role in Preview shows correct placeholder.

---

### [x] 1.10 -- iOS UI Tests for Routing
**Description:** `FamilyAppUITests/RoleRoutingTests.swift` with 3 tests (one per role). Use accessibility identifiers to assert correct view is displayed.
**Deliverables:**
- `FamilyAppUITests/RoleRoutingTests.swift`
- Accessibility identifiers on all role views
**Verification:** All 3 UI tests pass.

---

### [x] 1.11 -- Phase 1 Integration Smoke Test and Commit
**Description:** End-to-end: start backend, register admin, login, verify JWT, confirm iOS routing. Commit all Phase 1 work.
**Deliverables:**
- All Phase 1 code committed
**Verification:** Backend tests pass. iOS builds. Git status clean.

---

## Phase 2: Virtual Ledger & Cashflow

### [x] 2.1 -- PostgreSQL Transactions Table (Append-Only)
**Description:** Migration `003_create_transactions_table.sql`. Columns: id (UUID PK), user_id (FK), amount (NUMERIC 12,2), type (CHECK: credit/debit), description, reference_id (nullable UUID), created_at. Add RULE or trigger preventing UPDATE and DELETE. No updated_at column.
**Deliverables:**
- `database/migrations/003_create_transactions_table.sql`
**Verification:** INSERT succeeds. UPDATE and DELETE throw errors.

---

### [x] 2.2 -- Backend Ledger Balance Endpoint
**Description:** `GET /ledger/balance/:userId` in `backend/src/routes/ledger.js`. Compute SUM(credit) - SUM(debit). Admin can query any user; others only own. Protected by authenticate middleware.
**Deliverables:**
- `backend/src/routes/ledger.js` with balance endpoint
**Verification:** Correct balance returned. Non-admin querying another user gets 403.

---

### [x] 2.3 -- Backend Ledger Transaction History
**Description:** `GET /ledger/transactions/:userId` with pagination (?limit=20&offset=0). Same RBAC as balance.
**Deliverables:**
- Transaction history endpoint with pagination
**Verification:** 25 transactions -> default returns 20. limit=5&offset=20 returns 5.

---

### [x] 2.4 -- Backend Manual Deduction Endpoint
**Description:** `POST /ledger/deduction` (admin only via authorize('admin')). Accept {userId, amount, description}. Insert debit transaction. Return 201 with transaction and updated balance.
**Deliverables:**
- Deduction endpoint restricted to admin
**Verification:** Admin deduction succeeds. Teen gets 403.

---

### [x] 2.5 -- Backend Ledger Math Tests
**Description:** `backend/src/__tests__/ledger.test.js`. Tests: zero balance (no transactions), single credit, mixed credits/debits, concurrent deductions (Promise.all), negative amount rejected (400), overdraft behavior documented.
**Deliverables:**
- `backend/src/__tests__/ledger.test.js` with 6+ tests
**Verification:** `npm test -- ledger` passes.

---

### [x] 2.6 -- Backend Immutability Enforcement Test
**Description:** `backend/src/__tests__/ledger.immutability.test.js`. Tests: UPDATE on transactions throws error. DELETE on transactions throws error.
**Deliverables:**
- `backend/src/__tests__/ledger.immutability.test.js` with 2 tests
**Verification:** Both tests pass confirming UPDATE/DELETE blocked at DB level.

---

### [x] 2.7 -- iOS Transaction Model and LedgerService
**Description:** `Models/Transaction.swift` matching backend schema. `Services/LedgerService.swift` with fetchBalance, fetchTransactions, submitDeduction.
**Deliverables:**
- `Models/Transaction.swift`
- `Services/LedgerService.swift`
**Verification:** Build succeeds. Types match JSON contract.

---

### [x] 2.8 -- iOS LedgerViewModel
**Description:** `ViewModels/LedgerViewModel.swift` (ObservableObject). Published: balance, transactions, isLoading, errorMessage. Methods: loadBalance, loadTransactions, submitDeduction. Role-aware (admin can deduct, others cannot).
**Deliverables:**
- `ViewModels/LedgerViewModel.swift`
**Verification:** Build succeeds. No business logic in Views.

---

### [x] 2.9 -- iOS Admin Deduction Keypad UI
**Description:** `Views/Admin/LedgerSectionView.swift` with balance display and numeric keypad (0-9, decimal, clear, submit) + description field. Embedded in AdminDashboardView.
**Deliverables:**
- `Views/Admin/LedgerSectionView.swift`
- `AdminDashboardView.swift` updated
**Verification:** Preview shows keypad. Buttons update amount display.

---

### [x] 2.10 -- iOS Teen Read-Only Ledger History
**Description:** `Views/Teen/TeenLedgerView.swift` with balance header and scrollable transaction List. No edit/deduction controls. Embedded in TeenListView.
**Deliverables:**
- `Views/Teen/TeenLedgerView.swift`
**Verification:** Preview renders list. No deduction controls visible.

---

### [x] 2.11 -- Phase 2 Commit
**Description:** Run all backend tests. Verify iOS builds. Commit all Phase 2 work.
**Deliverables:**
- All Phase 2 code committed
**Verification:** `npm test` all green. `xcodebuild build` succeeds. Git status clean.

---

## Phase 3: Task & Chore Engine

### [x] 3.1 -- PostgreSQL Tasks Table Schema
**Description:** Migration `004_create_tasks_table.sql`. Columns: id (UUID PK), assignee_id (FK nullable), created_by (FK), title, description, reward_amount (NUMERIC, CHECK >= 0), status (CHECK: draft/assigned/pending_review/completed, DEFAULT draft), requires_photo (BOOLEAN DEFAULT false), photo_url (nullable), created_at, updated_at.
**Deliverables:**
- `database/migrations/004_create_tasks_table.sql`
**Verification:** Migration runs. Invalid status fails. requires_photo defaults false.

---

### [x] 3.2 -- Backend Task CRUD Endpoints
**Description:** `backend/src/routes/tasks.js`. POST /tasks (admin only, creates draft). GET /tasks (role-filtered). GET /tasks/:id. PATCH /tasks/:id (status transitions + assignment).
**Deliverables:**
- `backend/src/routes/tasks.js` with 4 endpoints
**Verification:** Admin creates task (201). Teen sees only assigned tasks. Child can't create (403).

---

### [x] 3.3 -- Backend Task State Machine
**Description:** `backend/src/services/taskStateMachine.js`. Export `validateTransition(currentStatus, newStatus, userRole)`. Rules: draft->assigned (admin), assigned->pending_review (assignee), pending_review->completed (admin). Photo required check at pending_review transition.
**Deliverables:**
- `backend/src/services/taskStateMachine.js`
- Integrated into PATCH /tasks/:id
**Verification:** Valid transitions succeed. Invalid transitions rejected.

---

### [x] 3.4 -- Backend Task State Machine Tests
**Description:** `backend/src/__tests__/taskStateMachine.test.js`. 7+ tests: all valid transitions, all invalid transitions, photo requirement enforcement.
**Deliverables:**
- `backend/src/__tests__/taskStateMachine.test.js`
**Verification:** `npm test -- taskStateMachine` all green.

---

### [x] 3.5 -- Backend Auto-Credit on Task Completion
**Description:** In PATCH /tasks/:id, when transitioning to completed: insert credit transaction with user_id=assignee_id, amount=reward_amount, reference_id=task.id. Wrap in database transaction (BEGIN/COMMIT).
**Deliverables:**
- Updated PATCH handler with atomic ledger credit
**Verification:** Complete a task -> credit row exists in transactions with correct amount and reference_id.

---

### [x] 3.6 -- Backend Integration Test: Task -> Ledger
**Description:** `backend/src/__tests__/taskLedger.integration.test.js`. Full flow: register admin+teen, create task (reward=5.00), assign to teen, teen->pending_review, admin->completed, assert teen balance=5.00, assert transaction.reference_id=task.id.
**Deliverables:**
- `backend/src/__tests__/taskLedger.integration.test.js`
**Verification:** `npm test -- taskLedger.integration` passes.

---

### [x] 3.7 -- iOS Task Model and TaskService
**Description:** `Models/Task.swift` with TaskStatus enum. `Services/TaskService.swift` with fetchTasks, createTask, updateTaskStatus.
**Deliverables:**
- `Models/Task.swift`
- `Services/TaskService.swift`
**Verification:** Build succeeds.

---

### [x] 3.8 -- iOS TaskListViewModel
**Description:** `ViewModels/TaskListViewModel.swift` (ObservableObject). Published: tasks, isLoading, errorMessage. Methods: loadTasks, completeTask, approveTask. Role-aware filtering.
**Deliverables:**
- `ViewModels/TaskListViewModel.swift`
**Verification:** Build succeeds.

---

### [x] 3.9 -- iOS Teen/Child Task Completion UI
**Description:** `Views/Teen/TeenTaskListView.swift` -- List with title, reward, "Mark Done" button. `Views/Child/ChildTaskGridView.swift` -- LazyVGrid of large icon cards with checkmark tap target.
**Deliverables:**
- `Views/Teen/TeenTaskListView.swift`
- `Views/Child/ChildTaskGridView.swift`
**Verification:** Previews render correctly. Teen=list rows, Child=grid cards.

---

### [x] 3.10 -- iOS Admin Task Inbox
**Description:** `Views/Admin/AdminTaskInboxView.swift`. List of pending_review tasks with swipe-right (approve) and swipe-left (reject). Shows title, assignee, reward, photo thumbnail. Integrated into AdminDashboardView.
**Deliverables:**
- `Views/Admin/AdminTaskInboxView.swift`
**Verification:** Preview shows list with swipe affordances.

---

### [x] 3.11 -- Phase 3 Commit
**Description:** Run all tests (auth + ledger + task + integration). Verify iOS builds. Commit.
**Deliverables:**
- All Phase 3 code committed
**Verification:** All tests pass. iOS builds. Git status clean.

---

## Phase 4: Logistics & NLP Ingestion

### [x] 4.1 -- Research LLM Structured Output APIs
**Description:** Use subagent to research OpenAI (response_format/json_schema), Anthropic (tool_use), Gemini (response_mime_type + response_schema) structured output capabilities. Document in `backend/docs/llm-structured-output-research.md`.
**Deliverables:**
- `backend/docs/llm-structured-output-research.md`
**Verification:** Document covers all 3 providers with working request examples.

---

### [x] 4.2 -- Define Event Draft JSON Schema
**Description:** Create `backend/src/schemas/eventDraft.json`. Fields: title (string), date (ISO 8601), time (HH:MM), location (string), participants (string[]), notes (string), confidence (number 0-1).
**Deliverables:**
- `backend/src/schemas/eventDraft.json`
**Verification:** Schema is valid JSON Schema.

---

### [x] 4.3 -- PostgreSQL Event Drafts Table
**Description:** Migration `005_create_event_drafts_table.sql`. Columns: id (UUID PK), raw_text (TEXT), parsed_data (JSONB), status (CHECK: draft/approved/rejected, DEFAULT draft), created_by (FK), created_at, updated_at.
**Deliverables:**
- `database/migrations/005_create_event_drafts_table.sql`
**Verification:** Migration runs. JSONB accepts valid JSON. Status constraint works.

---

### [x] 4.4 -- Backend LLM Router Service
**Description:** `backend/src/services/llmRouter.js`. Export async `parseMessage(rawText, provider?)`. Select provider from env, call API with schema, validate response with ajv. Zero access to transactions/tasks tables.
**Deliverables:**
- `backend/src/services/llmRouter.js`
- `ajv` dependency added
- `.env.example` updated with LLM_PROVIDER, API keys
**Verification:** Module exports parseMessage. API keys read from env only.

---

### [x] 4.5 -- Backend NLP Ingestion Endpoint
**Description:** `backend/src/routes/events.js`. POST /events/parse (rawText -> llmRouter -> insert draft). GET /events/drafts (admin). PATCH /events/drafts/:id (approve/reject).
**Deliverables:**
- `backend/src/routes/events.js` with 3 endpoints
**Verification:** POST returns structured JSON. GET lists drafts. PATCH changes status.

---

### [x] 4.6 -- Backend NLP Mock Test
**Description:** `backend/src/__tests__/nlpParser.test.js`. 5 informal WhatsApp messages, mock LLM responses, assert all validate against eventDraft schema with confidence 0-1.
**Deliverables:**
- `backend/src/__tests__/nlpParser.test.js` with 5 tests
**Verification:** `npm test -- nlpParser` passes all 5.

---

### [x] 4.7 -- iOS Share Extension
**Description:** Add `FamilyAppShare` extension target. Accept text input. Call POST /events/parse. Use App Groups for JWT sharing between main app and extension.
**Deliverables:**
- `ios-client/FamilyAppShare/` extension
- `ShareViewController.swift`
- App Group configured
**Verification:** Both targets build. Extension appears in share sheet.

---

### [x] 4.8 -- iOS Event Draft Model and Service
**Description:** `Models/EventDraft.swift` matching backend. `Services/EventService.swift` with parseMessage, fetchDrafts, updateDraftStatus.
**Deliverables:**
- `Models/EventDraft.swift`
- `Services/EventService.swift`
**Verification:** Build succeeds.

---

### [x] 4.9 -- iOS Admin Event Draft Review UI
**Description:** `Views/Admin/EventDraftReviewView.swift`. List of drafts with title, date/time, location, confidence (color: green>0.8, yellow 0.5-0.8, red<0.5). Swipe approve/reject. Collapsible raw text. `ViewModels/EventDraftViewModel.swift`.
**Deliverables:**
- `Views/Admin/EventDraftReviewView.swift`
- `ViewModels/EventDraftViewModel.swift`
**Verification:** Preview renders draft list with confidence indicators.

---

### [x] 4.10 -- Phase 4 Commit
**Description:** Run all tests. Verify both iOS targets build. Commit.
**Deliverables:**
- All Phase 4 code committed
**Verification:** All tests pass. Both iOS targets build. Git status clean.

---

## Phase 5: Security Audit & Hardening

### [x] 5.1 -- Audit: No API Keys in iOS Client
**Description:** Search `ios-client/` for hardcoded keys/secrets. Document in `docs/security-audit.md`.
**Deliverables:**
- `docs/security-audit.md` (section 1)
**Verification:** Grep for key patterns returns zero results.

---

### [x] 5.2 -- Audit: Prompt Injection Protection
**Description:** Review llmRouter.js for injection vulnerabilities. Add test with malicious rawText. Verify LLM service has no import of transactions/tasks modules.
**Deliverables:**
- Updated `docs/security-audit.md` (section 2)
- Injection test in `nlpParser.test.js`
**Verification:** Injection test passes. No ledger mutation possible.

---

### [x] 5.3 -- Audit: JWT Validation on All Routes
**Description:** Test every protected endpoint returns 401 without token. `backend/src/__tests__/security.routes.test.js`.
**Deliverables:**
- `backend/src/__tests__/security.routes.test.js`
- Updated `docs/security-audit.md` (section 3)
**Verification:** All protected routes return 401 without token.

---

### [x] 5.4 -- Audit: RBAC on All Routes
**Description:** Test wrong-role access returns 403 on all role-restricted endpoints. Add to security.routes.test.js.
**Deliverables:**
- Additional RBAC tests
**Verification:** All RBAC tests pass.

---

### [x] 5.5 -- Fix Vulnerabilities
**Description:** Address findings from 5.1-5.4. Add express-rate-limit and helmet. Apply to index.js.
**Deliverables:**
- All vulnerabilities fixed
- `express-rate-limit` and `helmet` added
**Verification:** All security tests pass. `npm audit` shows no high/critical issues.

---

### [x] 5.6 -- Final Test Suite and Documentation
**Description:** Run complete test suite. Build both iOS targets. Update root README.md with architecture, setup, testing, env vars, and API endpoint docs.
**Deliverables:**
- Updated `README.md`
- All tests passing
- Final commit
**Verification:** `npm test` all green. `xcodebuild build` succeeds. README is comprehensive.

---

## Phase 7: Task Management UX Overhaul

### [x] 7.1 -- Add due_date and notification_window to Tasks Schema
**Description:** New migration `006_add_task_scheduling.sql`. Add columns: `due_date` (DATE, nullable), `due_time` (TIME, nullable), `notification_minutes_before` (INTEGER, nullable, default 30). Update backend `POST /tasks` and `PATCH /tasks/:id` to accept and persist these fields.
**Deliverables:**
- `database/migrations/006_add_task_scheduling.sql`
- Updated `backend/src/routes/tasks.js` to handle new fields on create/update
**Verification:** Migration runs. Task creation with due_date succeeds. API returns new fields.

---

### [x] 7.2 -- Update iOS Task Model for Scheduling Fields
**Description:** Add `dueDate: String?`, `dueTime: String?`, `notificationMinutesBefore: Int?` to `Models/Task.swift` with matching CodingKeys. Update `TaskService.createTask()` to accept and send these fields.
**Deliverables:**
- Updated `Models/Task.swift`
- Updated `Services/TaskService.swift`
**Verification:** iOS builds. Model decodes new fields from API.

---

### [x] 7.3 -- Admin "Create Task" Form View
**Description:** `Views/Admin/CreateTaskView.swift` — a sheet/modal with: title, description, reward amount, assignee picker (from family members), due date picker, due time picker, notification window picker (15/30/60 min), requires_photo toggle. `ViewModels/CreateTaskViewModel.swift` — handles form state, validation, calls `TaskService.createTask()`, auto-assigns (draft -> assigned) if assignee selected.
**Deliverables:**
- `Views/Admin/CreateTaskView.swift`
- `ViewModels/CreateTaskViewModel.swift`
**Verification:** Preview renders form. All fields bound to view model.

---

### [x] 7.4 -- Redesign Admin Dashboard as TabView
**Description:** Convert `AdminDashboardView` from a single ScrollView into a `TabView` with 3 tabs:
1. **Today** — Daily task overview grouped by child, showing task title + status badge (assigned/pending_review/completed) + due time. "+" button in nav bar opens CreateTaskView.
2. **Money** — Ledger section (existing `LedgerSectionView` + per-child balance cards).
3. **Family** — Family members list + event drafts.
Move `AdminTaskInboxView` (pending reviews) into a section at the top of the Today tab.
**Deliverables:**
- Rewritten `Views/Admin/AdminDashboardView.swift` with TabView
- New `Views/Admin/AdminTodayView.swift` — today's tasks grouped by kid
**Verification:** Preview shows 3 tabs. Today tab lists tasks with status. Money tab shows ledger. Family tab shows members.

---

### [x] 7.5 -- Backend: Filter Tasks by Date
**Description:** Add `GET /tasks?date=YYYY-MM-DD` query param support. When provided, return only tasks where `due_date = date`. Admin sees all kids' tasks; kids see only their own. Also add `GET /tasks?status=assigned,pending_review` multi-status filter.
**Deliverables:**
- Updated `backend/src/routes/tasks.js` GET endpoint with date and status filters
**Verification:** `GET /tasks?date=2026-03-18` returns only today's tasks. Filters combine correctly.

---

### [x] 7.6 -- iOS Today View: Grouped Task List
**Description:** `AdminTodayView` fetches tasks for today (via date filter), groups them by assignee (child name), and displays each group as a section. Each task row shows: title, due time, status badge (color-coded: blue=assigned, orange=pending_review, green=completed). Tapping a pending_review task shows approve/reject actions inline.
**Deliverables:**
- `Views/Admin/AdminTodayView.swift` fully functional
- Task status badge component
**Verification:** Preview shows grouped tasks with status badges.

---

### [x] 7.7 -- Update Teen/Child Views to Show All Task Statuses
**Description:** Currently teen/child views only show `assigned` tasks. Update to show all statuses: assigned (actionable), pending_review (waiting), completed (done with checkmark). Group by status or show status badge on each row/card.
**Deliverables:**
- Updated `Views/Teen/TeenTaskListView.swift`
- Updated `Views/Child/ChildTaskGridView.swift`
- Updated `TaskListViewModel` to expose all tasks (not just assigned/pendingReview)
**Verification:** Teen sees tasks in all states. Child grid shows completed tasks grayed out.

---

### [x] 7.8 -- Backend + iOS Tests for New Features
**Description:** Backend tests for date filtering, new task fields. iOS syntax verification for all new/updated files.
**Deliverables:**
- `backend/src/__tests__/taskScheduling.test.js`
- All iOS files compile
**Verification:** `npm test` passes. iOS builds.

---

### [x] 7.9 -- Update ARCHITECTURE.md and Phase 7 Commit
**Description:** Update ARCHITECTURE.md with new task schema fields, new views, updated API contracts. Commit all Phase 7 work.
**Deliverables:**
- Updated `ARCHITECTURE.md`
- All Phase 7 code committed
**Verification:** Architecture doc reflects current system. Git status clean.

---

## Phase 8: Task CRUD + Local Notifications

### [x] 8.1 -- Backend DELETE + duplicate + PATCH full-edit
**Description:** Extend PATCH /tasks/:id to support editing title, description, rewardAmount, requiresPhoto without requiring status. Add DELETE /tasks/:id (admin only). Add POST /tasks/:id/duplicate (admin only).
**Deliverables:**
- Updated `backend/src/routes/tasks.js` with new routes and extended PATCH
**Verification:** DELETE returns 204. Duplicate returns 201 with new task. PATCH edits fields.

---

### [x] 8.2 -- iOS TaskService new methods
**Description:** Add updateTask, deleteTask, duplicateTask to TaskService.
**Deliverables:**
- Updated `ios-client/FamilyApp/Services/TaskService.swift`
**Verification:** Build succeeds.

---

### [x] 8.3 -- iOS CreateTaskViewModel/View edit mode
**Description:** Extend CreateTaskViewModel with editingTask init to pre-populate form. Extend CreateTaskView with edit init overload and dynamic title.
**Deliverables:**
- Updated `ios-client/FamilyApp/ViewModels/CreateTaskViewModel.swift`
- Updated `ios-client/FamilyApp/Views/Admin/CreateTaskView.swift`
**Verification:** Edit sheet pre-populates and saves correctly.

---

### [x] 8.4 -- iOS context menu + edit sheet in AdminTodayView
**Description:** Add context menu to TaskStatusRowView (Edit, Duplicate, Delete). Add edit sheet to AdminTodayView using sheet(item:).
**Deliverables:**
- Updated `ios-client/FamilyApp/Views/Admin/AdminTodayView.swift`
**Verification:** Long-press on task row shows Edit/Duplicate/Delete options.

---

### [x] 8.5 -- NotificationService + permission request + reschedule hooks
**Description:** Create NotificationService with rescheduleAll, cancel, schedule. Hook into loadTasks, completeTask, approveTask, deleteTask. Request permission at app launch.
**Deliverables:**
- New `ios-client/FamilyApp/Services/NotificationService.swift`
- Updated `ios-client/FamilyApp/ViewModels/TaskListViewModel.swift`
- Updated `ios-client/FamilyApp/FamilyAppApp.swift`
- Updated `ios-client/FamilyApp.xcodeproj/project.pbxproj`
**Verification:** Notification permission prompt appears at launch. Tasks schedule/cancel notifications correctly.
