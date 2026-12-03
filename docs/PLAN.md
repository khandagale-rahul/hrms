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

| #   | Milestone                                                                                                                               | Status |
| --- | --------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| 0   | Docs: requirements, clarifications, architecture, CLAUDE.md, .gitignore                                                                 | done   |
| 1   | Scaffold backend (generator output committed untouched)                                                                                 | done   |
| 2   | Backend setup: RSpec, FactoryBot, RuboCop, Pundit, pagy, `pg_trgm`, CI job                                                              | done   |
| 3   | Scaffold frontend (generator output committed untouched)                                                                                | done   |
| 4   | Frontend setup: Mantine, TanStack Query, React Router, Vitest + RTL + MSW, ESLint, Prettier, Vite `/api` proxy, CI job                  | done   |
| 5   | Reference data: countries, exchange_rates, departments, job_titles                                                                      | done   |
| 6   | Employees, employments, salaries, `current_employments` and `current_salaries` views, `Result`, `Employees::Create`, `Salaries::Record` | done   |
| 7   | Auth (users belong to employees, sessions, cookie), permissions, base API controller                                                    | done   |
| 8   | Employees API as vertical slices, one feature per commit (see below)                                                                    | todo   |
| 9   | Insights queries + endpoints (with `InsightsPolicy`)                                                                                    | todo   |
| 10  | Seed: 10,000 deterministic employees, HR + demo employee logins                                                                         | todo   |
| 11  | Frontend: login, layout, employees list, detail, forms, salary history, separate                                                        | todo   |
| 12  | Frontend: insights page, My profile                                                                                                     | todo   |
| 13  | Dockerfile, SPA fallback route, Kamal deploy to AWS Lightsail with own domain + TLS                                                     | todo   |
| 14  | Finish: README (setup, run, test, deploy, demo link), AI_USAGE.md, performance notes, video demo                                        | todo   |

## Where we are

Milestone 7 is done; milestone 8 is next.

Rule for every milestone: nothing is built ahead of the feature that uses it. A service, policy, helper or column lands in the same commit as the first endpoint that calls it. That is why milestone 6 left out `Employees::Update` and `Employments::Separate`, and why milestone 7 moved its policies, `salaries.changed_by_id` and the log filter into milestone 8.

### Milestone 7: auth (done)

- `users` belongs to `employees` (unique `employee_id`, login by the employee's email), `role` (`hr_manager` / `employee`, default `employee`) with a CHECK constraint, no name or email of its own. `User.authenticate_by_email` lets in active employees only.
- Cookie login for the API: signed, httpOnly, `SameSite=Strict`, `Secure` outside development and test. A login lasts one day (`Session::LIFETIME`): the cookie expires and the server refuses older sessions. `rate_limit` on login. Password reset is out of scope (REQUIREMENTS.md).
- `POST / GET / DELETE /api/session`. Returns `id`, `employee_id`, `full_name`, `email` and `permissions` (from `User::PERMISSIONS`, the one role-to-permission map), never the role name.
- `Api::BaseController`: `verify_authorized` after every action, `verify_policy_scoped` after `index`; `render_error` and `render_validation_errors` give one error shape, `{ "errors": { field: [messages] } }` with `base` for 401 / 403 / 404. `Api::SessionsController` skips `verify_authorized` (no record).

### Milestone 8: one feature per commit

Each commit carries service (if any) + policy rule and its spec + controller + serializer + request spec, and leaves the feature usable through the API.

Policy rules as they arrive: `EmployeePolicy` `create?` / `update?` / `separate?` need `employees.write`; `show?` needs `employees.read_all` or the own record; `index?` / `export?` need `employees.read_all`; its scope gives `employees.read_all` everyone, anyone else their own row (so others are 404). `SalaryPolicy`: `index?` any login, scope built on `EmployeePolicy::Scope` (who sees whom is defined once); `create?` needs `salaries.write`.

1. Create employee: `POST /api/employees` (`Employees::Create`, exists). First policy: adds `User#can?(permission)` (raises on an unknown permission, so a typo fails loudly) and a `can?` helper in `ApplicationPolicy`. Adds `salaries.changed_by_id` (FK to users; decide whether seeded rows may leave it empty) with an `actor:` argument on `Employees::Create`, and salary amounts to `filter_parameters`.
2. Show employee: `GET /api/employees/:id` (own record for the `employee` role; others 404)
3. Salary history and record salary: `GET / POST /api/employees/:id/salaries` (`Salaries::Record`, exists; gains the `actor:` argument)
4. Update employee: `Employees::Update` (profile fields only; ignores salary and employment keys) + `PATCH /api/employees/:id`
5. Separate employee: `Employments::Separate` (closes the open employment; rejects an already separated employee; ends the employee's sessions) + `POST /api/employees/:id/separation`
6. List: search, filters, sort, pagination (`EmployeeSearch` query object on the policy scope)
7. CSV export (same filters; formula-injection escaping)
8. `GET /api/lookups`

### Conventions so far

- Services: `Service.new(...).call` returns `Result.success(record)` or `Result.failure(errors)`, errors keyed by the field names the form sends. The salary currency always comes from the employee's country, never from input. A `RecordNotUnique` from a concurrent write becomes a field error, not a 500.
- Business rules live on the models (validations) and in the database (constraints); services orchestrate and translate errors.
- Specs that depend on "today" freeze time at 2026-03-10. Factories: `create(:employee, :active, hired_on:)` gives an employee with an open employment; `create(:salary)` builds an active employee in a country with its currency.
- Request specs log in with `sign_in_as(user)` (spec/support/auth_helpers.rb; the user factory's password is `s3cret-pass`). `create(:user)` is an `employee` login for an active employee; `create(:user, :hr_manager)` for HR.
- Controllers inherit `Api::BaseController`, find records through `policy_scope(...)` (out-of-scope ids raise RecordNotFound, so 404) and call `authorize`. Failed service results go to `render_validation_errors(result.errors)`.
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
