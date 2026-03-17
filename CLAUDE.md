# Project Overview
Family management application designed to handle task execution, financial tracking (allowances), and schedule coordination. The system requires a bifurcated UI to support three distinct user roles: Admin (Parent), Teen (Age 13+), and Child (Age 8).

# Tech Stack & Architecture
- **iOS Client:** Swift and SwiftUI. Must strictly adhere to the MVVM (Model-View-ViewModel) design pattern. Do not put business logic inside Views.
- **Backend:** Node.js with Express.
- **Database:** PostgreSQL for relational data. Redis for session/cache if needed.
- **Integration Layer:** All third-party LLM API calls (OpenAI, Anthropic, Gemini) must execute on the backend. Never store or expose API keys in the iOS client.
- **Modularity:** Design the architecture to be strictly modular. Features must be isolated to allow for easy maintenance, addition, and removal at scale without impacting the core system.

# Core Business Rules (CRITICAL)
- **Role-Based Access Control (RBAC):** The iOS UI must dynamically render the interface based on the JWT role (Admin = Dashboard, Teen = List/Mobile-first, Child = Visual/Icon-driven grid).
- **Ledger Immutability:** The `transactions` table in PostgreSQL must be strictly append-only. Never write `UPDATE` or `DELETE` queries for transaction records. To reverse a transaction, create a new offsetting transaction.
- **Task Verification:** Tasks flagged as `requires_photo` must enter a `Pending Review` state and cannot be marked `Completed` until an Admin approves.
- **LLM Sandboxing:** The NLP parser for WhatsApp messages must only have access to draft events. It must have zero access to the `transactions` or `tasks` tables.

# Code Style & Execution
- **Problem Solving:** Break down big problems into small, executable chunks before writing code.
- Use descriptive naming conventions for Swift (CamelCase for vars, PascalCase for Structs/Classes) and Node.js (camelCase).
- Prefer `async/await` over callbacks or raw promises in both Swift and Node.js.
- iOS Views must be broken down into small, reusable components.

# Workflow & Verification
- **Test-Driven:** Write unit tests for backend logic (especially Ledger math and LLM JSON parsing) and verify they pass before writing the corresponding UI.
- **Visual Verification:** Use screenshots or UI tests to verify the conditional rendering of the Teen vs. Child views.
- **Subagents for Research:** Use `use a subagent to...` when reading third-party API documentation (e.g., configuring structured output for the LLM pipeline) to preserve main context memory.
- **Context Management:** Run `/clear` between major feature implementations (e.g., after finishing the Ledger and before starting the NLP pipeline).

# Project Management
- **Tracking:** `PROJECT_PLAN.md` is the single source of truth for all development steps. It contains 54 steps across 6 phases with checkboxes, deliverables, and verification criteria.
- **Permission Gating:** Before starting any new step, ask the user for permission. Exceptions: if the user says "continue", "proceed", or "do the next N steps", execute without re-asking for each one.
- **Progress Updates:** Mark steps completed in `PROJECT_PLAN.md` immediately after finishing each one. Do not batch completions.
- **Phase Boundaries:** Run `/clear` after completing all steps in a phase before starting the next phase.
- **Completion Criteria:** Each step has deliverables and verification criteria -- both must be satisfied before marking a step complete.

# Architecture Maintenance Directive
- **Target File:** `ARCHITECTURE.md`
- **Role:** This file represents the ground truth for high-level system design, data flow, and module dependencies.

**Execution Rules:**
1. **Context Retrieval:** Read `ARCHITECTURE.md` before planning new features, investigating systemic bugs, or performing maintenance tasks.
2. **Structural Updates:** If a code implementation introduces a new module, alters an API contract, modifies database schemas, or changes cross-component data flow, update `ARCHITECTURE.md` to reflect these changes.
3. **Exclusion:** Do not update `ARCHITECTURE.md` for localized bug fixes, styling changes, or internal function refactoring that does not affect the broader system map.
4. **Validation:** Never write new architectural code without verifying the proposed design aligns with the current `ARCHITECTURE.md`. If a deviation is necessary, propose the change to the map first.
