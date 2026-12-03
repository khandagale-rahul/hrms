# CLAUDE.md

Working agreement for AI coding assistants on this repo. Read this before changing anything.

## Project

Salary management web app for ACME's HR Manager: 10,000 employees across multiple countries. Monorepo:

- `backend/`: Rails 8.1 API, PostgreSQL, RSpec
- `frontend/`: React + TypeScript (Vite), Mantine, TanStack Query, Vitest
- `docs/`: [REQUIREMENTS.md](docs/REQUIREMENTS.md), [ARCHITECTURE.md](docs/ARCHITECTURE.md), [PLAN.md](docs/PLAN.md), [CLARIFICATIONS.md](docs/CLARIFICATIONS.md), [AI_USAGE.md](docs/AI_USAGE.md)

This is a take-home assessment. Reviewers judge the code, the tests, the commit history and the docs. **Start every session by reading [docs/PLAN.md](docs/PLAN.md)**: it lists the deliverables, the milestones and where work stands. Mark a milestone done there when it is finished.

The docs are the source of truth. If a change conflicts with them, stop and ask. Do not silently diverge. If a decision changes, update the doc in the same change.

## How we work

- **Test first.** Write or update a failing spec, then the code that makes it pass, then refactor. No production code without a test that covers it.
- **Small steps.** One behaviour per change. Each change leaves the app working and all tests green.
- **Build only v1 scope, but keep the seams.** Don't build features outside REQUIREMENTS.md. Don't take shortcuts that block the extension points in ARCHITECTURE.md section 12 either (e.g. querying `Employee.all` instead of the policy scope, or checking role names in the UI).
- **Explain trade-offs.** When there is a real choice, say which option you picked and why in one or two lines. Don't list options you won't use.
- **Do not commit or push.** The human reviews every change and makes the commits. Suggest a commit message (Conventional Commits: `feat`, `fix`, `test`, `refactor`, `docs`, `chore`, with optional scope `backend` / `frontend`). Generator output (`rails new`, `npm create vite`) is committed untouched, separately from our changes.
- **Generators are run by the human.** For `rails new`, `npm create vite` and similar, give the exact command and wait.
- **Keep instructions simple.** Prefer the plainest commands and steps. No elaborate git manipulation (rewriting or splitting existing commits) unless asked.
- **Design for "how would you add X?"** Each design decision should leave a clear path for the next likely HRMS feature (more logins and roles, manager scope, approvals, import, audit). Record new seams in ARCHITECTURE.md section 12.

## Backend rules (Rails)

- **Layers:** controllers are thin (params → one service or query → render). Write-side rules live in `app/services` (one public `call`, returns a `Result`). Read-side logic lives in `app/queries`. JSON shape lives in `app/serializers` (plain Ruby). Who-can-do-what lives in `app/policies` (Pundit).
- **Authorization is mandatory:** every action calls `authorize`; every list starts from `policy_scope(...)`. Query objects receive a base relation; they never call `Employee.all`.
- **Current salary** is the `salaries` row with the latest `effective_on`, read through the `current_salaries` view. Never store a copy of it elsewhere. `salaries` rows are never updated or deleted.
- **Money:** `decimal`, never float. Aggregate in SQL, never by loading records into Ruby.
- **Integrity in the DB too:** NOT NULL, foreign keys, unique indexes, CHECK constraints alongside model validations.
- **Security:** allow-list sort params; never serialize `password_digest`; escape CSV cells starting with `= + - @`; out-of-scope records return 404.
- Avoid N+1 (`includes`). Add an index with every new filter or sort column.
- Add gems only with a stated reason. Prefer what Rails already provides.

## Frontend rules (React)

- Feature folders under `src/features/` (`auth`, `employees`, `insights`, `me`). Shared UI goes in `src/components`, helpers in `src/lib`, the HTTP client and types in `src/api`.
- Server state via TanStack Query only. No global state library.
- Gate UI with permissions (`can("salaries.write")`), never role names.
- List filters live in the URL query string.
- Show server validation errors next to the matching form field.
- TypeScript strict; no `any` without a comment explaining why.

## Tests

- Backend: RSpec + FactoryBot. Model, service, query, policy and request specs. Factories build the minimum data. Freeze time with `travel_to` when "today" matters. Never depend on seed data.
- Frontend: Vitest + React Testing Library + MSW. Test behaviour the user sees, not implementation details.
- Tests must be fast, deterministic and readable: one behaviour per example, descriptive names.
- Insight queries: assert against small hand-built datasets with known min / max / avg / median.

## Commands

<!-- Fill in as each app is scaffolded. -->

| Task | Command |
| --- | --- |
| Backend tests | `cd backend && bundle exec rspec` |
| Backend lint | `cd backend && bin/rubocop` |
| Seed 10k employees | `cd backend && bin/rails db:seed` |
| Frontend tests | `cd frontend && npm test` |
| Frontend lint / format / types | `cd frontend && npm run lint && npm run format:check && npm run typecheck` |

Run the relevant tests and linters before saying a change is done. Report failures as they are; do not skip or weaken tests to get green.

## Local toolchain

Ruby 4.0.10, Rails 8.1.4, Node 26, PostgreSQL 19, Docker. Use features these versions support; don't downgrade.

## AI usage log

When AI output was wrong, risky or needed meaningful correction (a bug, a security issue, a wrong assumption, over-engineering), add a short entry to `docs/AI_USAGE.md`: what was asked, what came back, what was changed and why.
