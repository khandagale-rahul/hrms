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
| 8   | Employees API as vertical slices, one feature per commit (see below)                                                                    | done   |
| 9   | Insights queries + endpoints (with `InsightsPolicy`)                                                                                    | todo   |
| 10  | Seed: 10,000 deterministic employees, HR + demo employee logins                                                                         | todo   |
| 11  | Frontend: login, layout, employees list, detail, forms, salary history, separate                                                        | todo   |
| 12  | Frontend: insights page, My profile                                                                                                     | todo   |
| 13  | Dockerfile, SPA fallback route, Kamal deploy to AWS Lightsail with own domain + TLS                                                     | todo   |
| 14  | Finish: README (setup, run, test, deploy, demo link), AI_USAGE.md, performance notes, video demo                                        | todo   |

## Where we are

Milestone 8 is done; milestone 9 is next.

Rule for every milestone: nothing is built ahead of the feature that uses it. A service, policy, helper or column lands in the same commit as the first endpoint that calls it. That is why milestone 6 left out `Employees::Update` and `Employments::Separate`, and why milestone 7 moved its policies, `salaries.changed_by_id` and the log filter into milestone 8.

### Milestone 7: auth (done)

- `users` belongs to `employees` (unique `employee_id`, login by the employee's email), `role` (`hr_manager` / `employee`, default `employee`) with a CHECK constraint, no name or email of its own. `User.authenticate_by_email` lets in active employees only.
- Cookie login for the API: signed, httpOnly, `SameSite=Strict`, `Secure` outside development and test. A login lasts one day (`Session::LIFETIME`): the cookie expires and the server refuses older sessions. `rate_limit` on login. Password reset is out of scope (REQUIREMENTS.md).
- `POST / GET / DELETE /api/session`. Returns `id`, `employee_id`, `full_name`, `email` and `permissions` (from `User::PERMISSIONS`, the one role-to-permission map), never the role name.
- `Api::BaseController`: `verify_authorized` after every action, `verify_policy_scoped` after `index`; `render_error` and `render_validation_errors` give one error shape, `{ "errors": { field: [messages] } }` with `base` for 401 / 403 / 404. `Api::SessionsController` skips `verify_authorized` (no record).

### Milestone 8: employees API (done)

One commit per endpoint, each with its service, policy rule, controller, serializer and specs.

| Endpoint                                 | Pieces                                                                            |
| ---------------------------------------- | --------------------------------------------------------------------------------- |
| `POST /api/employees`                    | `Employees::Create` (now takes `actor:`), `EmployeePolicy#create?`                |
| `GET /api/employees/:id`                 | `EmployeePolicy#show?` and `EmployeePolicy::Scope`                                |
| `GET / POST /api/employees/:id/salaries` | `Salaries::Record` (now takes `actor:`), `SalaryPolicy`                           |
| `PATCH /api/employees/:id`               | `Employees::Update`, `EmployeePolicy#update?`                                     |
| `POST /api/employees/:id/separation`     | `Employments::Separate`, `EmployeePolicy#separate?`, `Api::SeparationsController` |
| `GET /api/employees`                     | `EmployeeSearch` (app/queries), `EmployeePolicy#index?`, pagy                     |
| `GET /api/employees/export.csv`          | `EmployeeCsvSerializer`, `EmployeePolicy#export?`, `csv` gem                      |
| `GET /api/lookups`                       | `LookupsPolicy` (any login), `LookupsSerializer`                                  |

Decisions made in this milestone:

- `User#can?(permission)` raises on an unknown permission; policies call it through `ApplicationPolicy#can?`. `EmployeePolicy::Scope` is the one place that decides who sees whom (`employees.read_all`: everyone; any other login: its own row). `SalaryPolicy::Scope` builds on it.
- `salaries.changed_by_id` (FK to users) records who entered a salary. It is nullable: `NULL` means the row did not come through the app (the seed). Every write service that saves a salary takes a required `actor:`. Salary amounts are filtered from logs (`:amount`).
- Request bodies have a root key: `{ employee: {...} }`, `{ salary: {...} }`, `{ separation: {...} }`. A missing or empty body is a 400 in the error shape. Rails only wraps flat JSON into the model's columns, so a flat body would silently drop `hired_on` and `salary_amount`.
- `EmployeeSerializer`: profile with `country` / `department` / `job_title` as objects (id or code, plus name), `status` and the current employment's dates. No salary: the detail page reads pay from the salary history.
- Money and rates are JSON strings (`"1800000.00"`, `SalarySerializer.format_amount`), so the browser does not turn them into floats.
- `Employments::Separate` locks the open employment (`lock.find_by`), so a concurrent second separation gets "Employee is already separated". It deletes the employee's sessions in the same transaction.
- List: `q` matches a name containing the text (trigram index) or an exact employee code. Unknown filter values give an empty list. `sort` is `name` (btree index on `employees (full_name, id)`) or `salary`, which orders by the **USD value** (`current_salaries.amount * exchange_rates.usd_per_unit`, `NULLS LAST`), so currencies compare fairly (ARCHITECTURE.md section 3). Rows add `salary: { amount, currency, amount_usd }`; `meta: { page, per_page, total_count, total_pages }`; 25 per page, at most 100.
- CSV export: the list's search, filters and sort, every matching row. Rows come from `EmployeeListSerializer.row`, so list and export show the same values. Cells starting with `= + - @`, tab or CR get a leading `'`. UTF-8 BOM for Excel. The file is built in memory, which is fine for 10,000 rows.

### Notes for milestone 9 (insights)

- `InsightsPolicy` needs `insights.read`. Insight queries take `policy_scope(Employee)` as their base relation, like `EmployeeSearch`.
- Join `current_salaries` and `exchange_rates` the way `EmployeeSearch#with_current_salary` does; count active employees only (`Employee.active`).
- **Mixed currencies after a country change:** `Employees::Update` allows changing an employee's country, and their current salary stays in the old currency until HR records a new one. Local-currency country stats must count only salaries whose currency is the country's currency (or group by currency), or they would add up different currencies. USD figures are unaffected.

### Notes for milestone 10 (seed)

- Seeded salaries leave `changed_by_id` empty.
- Seeded employees need an open employment and a first salary effective from `hired_on`, in the country's currency, as `Employees::Create` leaves them.

### Conventions so far

- Services: `Service.new(...).call` returns `Result.success(record)` or `Result.failure(errors)`, errors keyed by the field names the form sends. The salary currency always comes from the employee's country, never from input. A `RecordNotUnique` from a concurrent write becomes a field error, not a 500.
- Business rules live on the models (validations) and in the database (constraints); services orchestrate and translate errors.
- Specs that depend on "today" freeze time at 2026-03-10. Factories: `create(:employee, :active, hired_on:)` gives an employee with an open employment; `create(:salary)` builds an active employee in a country with its currency.
- Request specs log in with `sign_in_as(user)` (spec/support/auth_helpers.rb; the user factory's password is `s3cret-pass`). `create(:user)` is an `employee` login for an active employee; `create(:user, :hr_manager)` for HR.
- Controllers inherit `Api::BaseController`, find records through `policy_scope(...)` (out-of-scope ids raise RecordNotFound, so 404) and call `authorize`. Failed service results go to `render_validation_errors(result.errors)`.
- Controllers keep a private `find_employee` (through `policy_scope(Employee)`) and a private `*_params` with `params.expect(root: [...])`.
- Read-side queries live in `app/queries`, take a base relation and return a relation. When a query adds `select` columns and filters on joined tables, the controller uses `preload`, not `includes`: `includes` would switch to one big JOIN query and drop the extra columns.
- pagy 43 has a new API: `include Pagy::Method`, then `pagy(:offset, relation, limit:, client_limit:, limit_key: "per_page")` returns `[pagy, records]`. A page past the end is empty, not an error.
- `csv` is a bundled gem since Ruby 3.4 and is in the Gemfile.
- Spec pitfalls met this milestone: a helper `def search(params = {})` called as `search(q: "x")` gets keyword arguments, so use `**params`; `.last` on a relation ordered by raw SQL raises `IrreversibleOrderError`, so call `.to_a.last`; a has_many association caches its rows, so `reload` it after a `delete_all`.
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
