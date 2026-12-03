# Plan and progress

Living checklist for finishing the assessment. Update the status when a milestone is done.

## Deliverables (from the assessment brief)

- [ ] One-page requirements document: goal, scope, features, what is left out and why
- [ ] End-to-end working software: backend (Rails, relational DB) + UI (React, component library)
- [ ] Seed script with 10,000 employees
- [ ] Meaningful, fast, deterministic unit tests for the core functionality
- [ ] Incremental commits that show how the solution evolved
- [ ] Artifacts: requirements, design notes, architecture, AI prompts / usage, trade-offs, performance considerations
- [ ] Deployed app
- [ ] Video demo
- [ ] Repository link sent by replying to the assessment email

What reviewers look for: clear thinking, thoughtful architecture, clean code, meaningful tests, intentional use of AI, product thinking. Good judgment, not the most complex system.

## Toolchain (local)

Ruby 4.0.10 · Rails 8.1.4 · Node 26 · npm 11 · PostgreSQL 19 · Docker 29

## Milestones

Each milestone is several small commits. Specs come before or with the code.

| #   | Milestone                                                                                                                            | Status |
| --- | ------------------------------------------------------------------------------------------------------------------------------------ | ------ |
| 0   | Docs: requirements, clarifications, architecture, CLAUDE.md, .gitignore                                                              | done   |
| 1   | Scaffold backend (generator output committed untouched)                                                                              | done   |
| 2   | Backend setup: RSpec, FactoryBot, RuboCop, Pundit, pagy, `pg_trgm`, CI job                                                           | done   |
| 3   | Scaffold frontend (generator output committed untouched)                                                                             | done   |
| 4   | Frontend setup: Mantine, TanStack Query, React Router, Vitest + RTL + MSW, ESLint, Prettier, Vite `/api` proxy, CI job               | done   |
| 5   | Reference data: countries, exchange_rates, departments, job_titles                                                                   | done   |
| 6   | Employees, employments, salaries, `current_employments` and `current_salaries` views, `Result`, `Employees::Create`, `Salaries::Record` | done   |
| 7   | Auth (users belong to employees, sessions, cookie) + Pundit policies and scopes; `salaries.changed_by_id`                          | todo   |
| 8   | Employees API as vertical slices, one feature per commit (see below)                                                                | todo   |
| 9   | Insights queries + endpoints                                                                                                         | todo   |
| 10  | Seed: 10,000 deterministic employees, HR + demo employee logins                                                                      | todo   |
| 11  | Frontend: login, layout, employees list, detail, forms, salary history, separate                                                     | todo   |
| 12  | Frontend: insights page, My profile                                                                                                  | todo   |
| 13  | Dockerfile, SPA fallback route, Kamal deploy to AWS Lightsail with own domain + TLS                                                  | todo   |
| 14  | Finish: README (setup, run, test, deploy, demo link), AI_USAGE.md, performance notes, video demo                                     | todo   |

## Where we are

Milestone 6 is done; milestone 7 is next. Before starting it, push `main` and confirm CI is green: it is the first CI run that loads `db/structure.sql`. If "Prepare database" fails on `psql`, install `postgresql-client-19` in the backend job.

Milestone 6 was cut short on purpose: `Employees::Update` and `Employments::Separate` are not built yet. Each lands in milestone 8 together with its endpoint, so the history shows complete features rather than services waiting for a controller. Controllers wait for milestone 7 because every action must call `authorize`.

### Milestone 7: auth and policies

1. Human runs `bin/rails generate authentication`; commit its output untouched. Then adapt: `users` belongs to `employees` (unique `employee_id`, login by the employee's email), `role` (`hr_manager` / `employee`) with a CHECK constraint, no separate name or email on users.
2. API mode: add cookie middleware back; signed, httpOnly, `Secure`, `SameSite=Strict` session cookie. `rate_limit` on login.
3. `POST / GET / DELETE /api/session`. `GET` returns the user, `employee_id` and permissions (`employees.read_all`, `salaries.write`, `insights.read`, ...), mapped from the role in one place. Login requires an active employee (open employment).
4. Base API controller: `verify_authorized`, `verify_policy_scoped`, and `rescue_from` mapping 401 / 403 / 404 / 422 to one JSON error shape (ARCHITECTURE.md section 4).
5. Policies with specs for each role and action: `EmployeePolicy` (+ scope: HR all, employee own row), `SalaryPolicy`, `InsightsPolicy`.
6. `salaries.changed_by_id` (FK to users) and an `actor:` argument on `Employees::Create` and `Salaries::Record`.
7. Salary amounts in `filter_parameters`.

### Milestone 8: one feature per commit

Each commit carries service (if any) + policy use + controller + serializer + request spec, and leaves the feature usable through the API.

1. Create employee: `POST /api/employees` (`Employees::Create`, exists)
2. Show employee: `GET /api/employees/:id` (own record for the `employee` role; others 404)
3. Salary history and record salary: `GET / POST /api/employees/:id/salaries` (`Salaries::Record`, exists)
4. Update employee: `Employees::Update` (profile fields only; ignores salary and employment keys) + `PATCH /api/employees/:id`
5. Separate employee: `Employments::Separate` (closes the open employment; rejects an already separated employee; ends the employee's sessions) + `POST /api/employees/:id/separation`
6. List: search, filters, sort, pagination (`EmployeeSearch` query object on the policy scope)
7. CSV export (same filters; formula-injection escaping)
8. `GET /api/lookups`

### Conventions so far

- Services: `Service.new(...).call` returns `Result.success(record)` or `Result.failure(errors)`, errors keyed by the field names the form sends. The salary currency always comes from the employee's country, never from input. A `RecordNotUnique` from a concurrent write becomes a field error, not a 500.
- Business rules live on the models (validations) and in the database (constraints); services orchestrate and translate errors.
- Specs that depend on "today" freeze time at 2026-03-10. Factories: `create(:employee, :active, hired_on:)` gives an employee with an open employment; `create(:salary)` builds an active employee in a country with its currency.
- annotaterb puts its schema block below a new model's class comment; move the class comment back down to sit directly above `class`.

## Scaffold commands (the human runs these)

```bash
# Milestone 1, from the repo root
rails new backend --api -d postgresql -T --skip-git
# Milestone 3, from the repo root
npm create vite@latest frontend -- --template react-ts
```

Rails 8 also generates its own `backend/.github/` CI files. Move CI to the root `.github/workflows/` during milestone 2. The generated Kamal files stay: Kamal deploys to Lightsail in milestone 13.

## Open questions

Clarification round 2 (docs/CLARIFICATIONS.md) is drafted. Until answers arrive, build on the stated defaults.
