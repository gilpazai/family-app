# Family Management App

A three-tier family management platform supporting task execution, financial tracking (allowances), and schedule coordination via NLP ingestion. Designed for three distinct user roles: **Admin (Parent)**, **Teen (13+)**, and **Child (8)**.

---

## Architecture

```
┌──────────────────────────────────────────┐
│             iOS Client (SwiftUI)          │
│   Admin UI  │  Teen UI  │  Child UI       │
└────────────────────┬─────────────────────┘
                     │ HTTPS + JWT
                     ▼
┌──────────────────────────────────────────┐
│           Backend (Node.js / Express)     │
│  Auth  │ Ledger │ Tasks │ Events/NLP      │
└─────────┬────────┴───────┴───────────────┘
          │                        │
          ▼                        ▼
   PostgreSQL (primary)     LLM APIs (external)
                            OpenAI / Anthropic / Gemini
```

See [`ARCHITECTURE.md`](./ARCHITECTURE.md) for full component diagrams, API contracts, data flow, and security model.

---

## Project Structure

```
├── backend/               Node.js / Express API
│   ├── src/
│   │   ├── index.js       App entry point (helmet, rate-limit, routes)
│   │   ├── config/        Database pool (pg)
│   │   ├── middleware/    JWT authenticate + role authorize
│   │   ├── routes/        auth, ledger, tasks, events
│   │   ├── services/      taskStateMachine, llmRouter (sandboxed)
│   │   └── schemas/       eventDraft.json (AJV schema)
│   └── __tests__/         Jest + Supertest test suite
├── database/
│   └── migrations/        001–005 SQL migrations (apply in order)
├── ios-client/            SwiftUI app (MVVM)
│   ├── FamilyApp/
│   │   ├── Models/        User, Transaction, Task, EventDraft
│   │   ├── ViewModels/    Login, Ledger, TaskList, EventDraft
│   │   ├── Views/         Admin, Teen, Child role views
│   │   └── Services/      Auth, Ledger, Task, Event, Session, Keychain
│   └── FamilyAppShare/    iOS Share Extension (WhatsApp → NLP pipeline)
└── docs/
    └── security-audit.md  Phase 5 security audit report
```

---

## Setup

### Backend

```bash
cd backend
cp .env.example .env        # fill in DATABASE_URL, JWT_SECRET, LLM keys
npm install
npm run dev                 # nodemon dev server on PORT (default 3000)
```

### Database

```bash
cd database
./run_migrations.sh         # applies migrations 001–005 in order
```

**Requirements:** PostgreSQL 15+, `uuid-ossp` extension.

### iOS

Open `ios-client/FamilyApp.xcodeproj` in Xcode (iOS 17.0+ deployment target). Build and run on simulator or device. Set the base URL in `AuthService.swift` to point at your running backend.

---

## Environment Variables

| Variable | Used By | Description |
|----------|---------|-------------|
| `PORT` | backend | Express listen port (default 3000) |
| `DATABASE_URL` | backend | PostgreSQL connection string |
| `JWT_SECRET` | backend | Secret for signing/verifying JWTs (24h expiry) |
| `LLM_PROVIDER` | llmRouter | `openai` \| `anthropic` \| `gemini` |
| `OPENAI_API_KEY` | llmRouter | Only present on backend |
| `ANTHROPIC_API_KEY` | llmRouter | Only present on backend |
| `GEMINI_API_KEY` | llmRouter | Only present on backend |

---

## Running Tests

```bash
cd backend
npm test
```

**Test suites (64 tests total):**
- `auth.routes.test.js` — registration, login, JWT validation
- `ledger.test.js` — balance math, deductions, pagination
- `ledger.immutability.test.js` — UPDATE/DELETE blocked at DB level
- `taskStateMachine.test.js` — all valid/invalid state transitions
- `taskLedger.integration.test.js` — full flow: task complete → ledger credit
- `nlpParser.test.js` — LLM mock parsing + schema validation + injection test
- `security.routes.test.js` — 401 on all protected routes, 403 on wrong role

---

## API Endpoints

All protected routes require `Authorization: Bearer <JWT>`.

### Auth (`/auth`)
| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | /auth/register | public | Create user. Body: `{email, password, displayName, role, dateOfBirth}` |
| POST | /auth/login | public | Returns `{token, user}` |

Rate-limited: 10 requests per 15 minutes per IP.

### Ledger (`/ledger`)
| Method | Path | Role | Description |
|--------|------|------|-------------|
| GET | /ledger/balance/:userId | any | Admin: any user. Others: own only. |
| GET | /ledger/transactions/:userId | any | Paginated (`?limit&offset`). Same RBAC. |
| POST | /ledger/deduction | admin | Body: `{userId, amount, description}` |

> The `transactions` table is append-only. Balance = `SUM(credits) - SUM(debits)`. A DB-level RULE prevents `UPDATE`/`DELETE`.

### Tasks (`/tasks`)
| Method | Path | Role | Description |
|--------|------|------|-------------|
| POST | /tasks | admin | Create draft task |
| GET | /tasks | any | Admin: all. Others: assigned only. |
| GET | /tasks/:id | any | Single task (non-admin: own only) |
| PATCH | /tasks/:id | any | Status transition, validated by state machine |

**Task states:** `draft → assigned → pending_review → completed` (with reject path back to `assigned`). Completing a task auto-inserts a ledger credit atomically.

### Events / NLP (`/events`)
| Method | Path | Role | Description |
|--------|------|------|-------------|
| POST | /events/parse | any | `{rawText}` → LLM parse → event draft |
| GET | /events/drafts | admin | List drafts with `status='draft'` |
| PATCH | /events/drafts/:id | admin | `{status: 'approved'|'rejected'}` |

---

## Security

| Concern | Mechanism |
|---------|-----------|
| Authentication | JWT (24h), `Authorization: Bearer` header |
| Role enforcement | `authorize(...roles)` middleware on every restricted route |
| API key secrecy | LLM keys in backend `.env` only — never sent to iOS client |
| Ledger integrity | DB-level RULE blocks `UPDATE`/`DELETE` on `transactions` |
| LLM sandboxing | `llmRouter.js` has zero access to `transactions`/`tasks` tables |
| Prompt injection | User text is framed as data in system prompt; output validated against JSON schema before any DB write |
| HTTP hardening | `helmet` middleware (CSP, HSTS, X-Content-Type-Options, etc.) |
| Rate limiting | `express-rate-limit` on `/auth/*` (10 req / 15 min) |

See [`docs/security-audit.md`](./docs/security-audit.md) for the full Phase 5 audit report.
