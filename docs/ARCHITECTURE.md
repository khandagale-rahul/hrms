# Architecture

> Companion to [REQUIREMENTS.md](REQUIREMENTS.md). Explains how the system is built and why.

## 1. Overview

One monorepo, two apps, one deployable.

```mermaid
flowchart LR
    HR[HR Manager<br/>browser]
    EMP[Employee<br/>browser]
    subgraph Deployed service
        SPA[React SPA<br/>static build in Rails public/]
        API[Rails API<br/>/api/*]
    end
    DB[(PostgreSQL)]

    HR -->|HTTPS| SPA
    EMP -->|HTTPS| SPA
    SPA -->|JSON over same origin<br/>session cookie| API
    API --> DB
```

- **Frontend:** React + TypeScript (Vite). Talks only to `/api/*`.
- **Backend:** Rails 8.1 in API mode. Owns validation, business rules, **authorization** and all aggregation.
- **Who can log in:** every login belongs to an employee. The HR Manager is an employee with the `hr_manager` role; any other employee with a login gets the `employee` role and sees only their own profile and salary history. v1 is built for the HR Manager, but adding logins for everyone is a data change, not a code change (section 12).
- **Database:** PostgreSQL. Aggregations (including median) run in SQL.
- **Deployment:** a single container. The React build is copied into Rails `public/`, so the SPA and the API share one origin: no CORS, and a plain httpOnly session cookie works. Any non-`/api` path that is not a file falls back to `index.html`, so deep links like `/employees/42` work after a page refresh.
- **Local development:** Rails on `:3000`, Vite dev server on `:5173` with a proxy for `/api` to Rails. The browser still sees one origin, so development behaves like production.

## 2. Repository layout

```
hrms/
├── backend/                 Rails API
├── frontend/                React + Vite
├── docs/
│   ├── REQUIREMENTS.md
│   ├── ARCHITECTURE.md
│   ├── CLARIFICATIONS.md
│   └── AI_USAGE.md          prompts, how AI was used, what was corrected
├── CLAUDE.md                working agreement for AI tools (conventions, TDD, layers)
├── .github/workflows/ci.yml
├── Dockerfile               multi-stage: build frontend → copy into backend
└── README.md                setup, run, test, deploy, demo link
```

## 3. Data model

```mermaid
erDiagram
    COUNTRIES ||--o{ EMPLOYEES : "works in"
    DEPARTMENTS ||--o{ EMPLOYEES : "belongs to"
    JOB_TITLES ||--o{ EMPLOYEES : holds
    EMPLOYEES ||--o{ EMPLOYMENTS : "employed during"
    EMPLOYEES ||--o{ SALARIES : has
    EMPLOYEES ||--o| USERS : "logs in as"
    USERS ||--o{ SALARIES : "recorded by"
    USERS ||--o{ SESSIONS : has
    EXCHANGE_RATES ||--o{ COUNTRIES : "currency of"

    COUNTRIES {
        string code PK "ISO 3166 alpha-2"
        string name
        string currency_code "ISO 4217"
    }
    EXCHANGE_RATES {
        string currency_code PK
        decimal usd_per_unit "18,8"
        date as_of
    }
    DEPARTMENTS {
        bigint id PK
        string name UK
    }
    JOB_TITLES {
        bigint id PK
        string name UK
    }
    EMPLOYEES {
        bigint id PK
        string employee_code UK "EMP-00001"
        string full_name
        string email UK "case-insensitive"
        string country_code FK
        bigint department_id FK
        bigint job_title_id FK
    }
    EMPLOYMENTS {
        bigint id PK
        bigint employee_id FK
        date hired_on
        date separated_on "null while employed"
        string separation_category "resigned | terminated | retired | deceased | absconded"
        text separation_reason "optional note"
    }
    SALARIES {
        bigint id PK
        bigint employee_id FK
        decimal amount "14,2"
        string currency "ISO 4217"
        date effective_on
        bigint changed_by_id FK "user who entered it; null for seeded rows"
    }
    USERS {
        bigint id PK
        bigint employee_id FK,UK
        string password_digest
        string role "hr_manager | employee"
    }
    SESSIONS {
        bigint id PK
        bigint user_id FK
        string ip_address
        string user_agent
    }
```

All tables also have `created_at` / `updated_at`. `exchange_rates` holds one current rate per currency, including `USD = 1`; rate history is out of scope for v1.

Design notes:

- **A user is a login, not a person.** `users` holds only credentials and a role, and points to exactly one employee. Name, email and everything else about the person live on `employees`, so there is one record per human. Login uses the employee's work email. An employee without a `users` row simply cannot log in.
- **Employment periods live in `employments`, not on `employees`.** An employee is the person; an employment is one period of working for ACME, from `hired_on` to `separated_on`. Leaving (resigning, being terminated, retiring, death, absconding) is recorded on that row with a category and an optional free-text reason. The employee is **active while their latest employment is open** (`separated_on IS NULL`). A `current_employments` view (latest `hired_on` per employee, same pattern as `current_salaries`) is the one place that defines "active". The employee record, employee code and login stay the same across periods, so a rehire is a new `employments` row, not a new employee.
- **Lookup tables for department and job title**, not free text. Free text splits stats ("Software Engineer" vs "software engineer"), and lookup tables give the UI clean filter dropdowns.
- **Employee codes come from the database.** `employee_code` defaults to `'EMP-' || lpad(nextval('employee_code_seq'), 5, '0')`, so concurrent creates never collide and the app never computes "the next code". The code cannot change once saved. Five digits allow 99,999 employees; widening it later is a format change only.
- **`salaries` is the single source of truth for pay.** Each row is "from `effective_on`, this employee is paid `amount` in `currency`". The **current salary is the row with the latest `effective_on`**. There is no copy on `employees`, so the two can never disagree. Rows are never updated or deleted: a correction is a new row.
- **A `current_salaries` database view** (`SELECT DISTINCT ON (employee_id) ... ORDER BY employee_id, effective_on DESC`) gives one row per employee. The list, sort, export and insights queries join this view, so "which salary is current" is defined in exactly one place.
- **Currency lives on each salary row**, validated against the employee's country currency at the time it is recorded. If an employee moves country, the new salary is recorded in the new currency and the history keeps the old ones. A new salary cannot be dated before the latest salary in another currency, so new-currency pay never lands in the old country's period. The date of the move is not stored, so a correction for the period before a move cannot be entered in v1; storing country changes as dated rows (like `employments`) would lift that.
- **Money is `decimal`**, never float. Conversion to USD happens only in insight queries, display and the employees list's salary sort (so salaries in different currencies compare fairly).
- **Constraints live in the database too:** NOT NULL, unique indexes, foreign keys, and `CHECK (amount > 0)`. Model validations give friendly messages; the database guarantees integrity.

Indexes: unique `users.employee_id`, `country_code`, `department_id`, `job_title_id`, unique `employee_code`, unique `lower(email)`, unique `(employee_id, effective_on)` on `salaries` and unique `(employee_id, hired_on)` on `employments` (each also serves its view), a partial unique index on `employments(employee_id) WHERE separated_on IS NULL` (at most one open employment), and a `pg_trgm` GIN index on `full_name` for fast "contains" search.

### Business rules

Salaries:

- `effective_on` must be on or after the current employment's `hired_on` and **not in the future**. Scheduled future raises are out of scope for v1.
- One salary per employee per `effective_on` date, enforced by a unique index. This also settles concurrent writes: the second insert fails cleanly instead of creating an ambiguous "current" salary.
- Backdated rows are allowed (e.g. entering a forgotten raise). Because "current" is always computed from the latest date, inserting rows out of order cannot corrupt it.
- The previous amount and the raise percentage are not stored; the UI computes them from adjacent rows when showing history.

Separation:

- A separation closes the open employment: `separated_on` (on or after `hired_on` and the employment's latest salary, not in the future), a required `separation_category` (resigned, terminated, retired, deceased, absconded) and an optional `separation_reason`. The database checks that date and category are set together.
- Separated employees stay readable and exportable, but cannot get new salaries or be separated again. Recording a salary and separating both lock the open employment row, so the two cannot interleave.
- Separating an employee also ends their sessions. Login requires an open employment, so there is no login flag to keep in sync.
- Re-hiring is out of scope for v1. The data model already supports it: a rehire inserts a new open `employments` row for the same employee (section 12).

## 4. Backend design

Layers, each with one job:

| Layer         | Responsibility                                                                 | Examples                                                                                          |
| ------------- | ------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------- |
| Controllers   | Parse params, call one service or query, render. No business logic.            | `Api::EmployeesController`                                                                        |
| Services      | Write-side business rules, one public `call`, run in a transaction.            | `Employees::Create`, `Employees::Update`, `Employments::Separate`, `Salaries::Record`             |
| Policies      | Who may do what, and which rows they may see (Pundit).                          | `EmployeePolicy`, `SalaryPolicy`, `InsightsPolicy`                                                |
| Query objects | Read-side: filtering, sorting, aggregation. Return relations or plain structs. | `EmployeeSearch`, `Insights::CountryStats`, `Insights::JobTitleStats`, `Insights::DepartmentCost` |
| Serializers   | Plain Ruby objects that shape JSON. No gem.                                    | `EmployeeSerializer`                                                                              |
| Models        | Associations, validations, scopes.                                             | `Employee`, `Salary`, `User`                                                                      |

Services return a small result object (`success?`, `record`, `errors`) so controllers map results to HTTP status the same way everywhere.

**Authorization (Pundit):** every controller action calls `authorize`, and every list starts from `policy_scope(Employee)`. `verify_authorized` and `verify_policy_scoped` run after each action, so an endpoint that forgets authorization fails its tests instead of leaking data.

| Action | `hr_manager` | `employee` |
| --- | --- | --- |
| List / search / export employees | all | not allowed |
| View employee profile and salary history | any | own only |
| Create / edit / separate employee, record salary | yes | no |
| Insights | yes | no |

**Query objects take a base relation**, never `Employee.all`. Controllers pass the policy scope in, e.g. `Insights::CountryStats.new(policy_scope(Employee))`. Today HR's scope is everyone; when a narrower scope appears (a manager's team, one country's HR), every list, export and insight follows it with no change to the queries.

**Error handling:** one `rescue_from` block in the base API controller maps `ActiveRecord::RecordNotFound` to `404`, `Pundit::NotAuthorizedError` to `403`, failed service results to `422`, and a missing session to `401`, all with the same JSON error shape. Records outside the user's scope return `404`, not `403`, so their existence is not revealed.

**Input safety:** sort columns and directions are checked against an allow-list before they reach SQL. `per_page` is clamped. Unknown filter values return an empty result, not an error.

**Insights in SQL:** for example, country stats use `MIN`, `MAX`, `AVG`, `percentile_cont(0.5) WITHIN GROUP (ORDER BY amount)` and `COUNT` over `current_salaries` joined to `employees`, grouped by country and filtered to active employees (open row in `current_employments`). Values are returned in local currency and in USD (joined to `exchange_rates` on the salary's currency). Department cost is **USD only**, because a department spans currencies and adding mixed currencies is meaningless.

**Authentication:** Rails 8 built-in authentication generator (`has_secure_password`, database-backed `sessions`), adapted for API mode. API mode drops cookie support, so `ActionDispatch::Cookies` and `ActionController::Cookies` are added back. The session id is in a signed, httpOnly, `Secure`, `SameSite=Strict` cookie. A login lasts at most one day: the cookie expires after a day and the server refuses sessions older than that, so a copied cookie cannot outlive it. Login is rate-limited (Rails 8 `rate_limit`). Together with `SameSite=Strict` and JSON-only requests, this covers CSRF without tokens. The seed creates an HR Manager login and one ordinary employee login for the demo, with passwords from environment variables.

**Sensitive data:** salary amounts are added to `filter_parameters`, so they never appear in logs. CSV export escapes cells that start with `=`, `+`, `-` or `@`, so a value cannot run as a formula when HR opens the file in Excel (CSV injection).

Backend folder structure:

```
backend/app/
├── controllers/api/   base_controller, sessions, lookups, employees, salaries, separations, insights/*
├── policies/          application_policy, employee_policy, salary_policy, insights_policy
├── services/          employees/{create,update}.rb, employments/separate.rb, salaries/record.rb, result.rb
├── queries/           employee_search.rb, insights/{country_stats,job_title_stats,department_cost}.rb
├── serializers/       employee_serializer.rb, salary_serializer.rb, session_serializer.rb
└── models/            employee, salary, user, session, country, department, job_title, exchange_rate
```

**Gems kept to a minimum:** `pundit` (authorization), `pagy` (pagination), `faker` (seed only), `annotaterb` (development only: column summary at the top of each model, since `structure.sql` is hard to scan), `rspec-rails`, `factory_bot_rails`, `rubocop-rails-omakase`.

## 5. API

All under `/api`, JSON. Validation errors return `422` with `{ "errors": { "field": ["message"] } }` so the UI can put each message next to its field.

| Method              | Path                                   | Purpose                                                                                                                    |
| ------------------- | -------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| POST / GET / DELETE | `/session`                             | Log in, current user, log out. `GET` returns the user, their `employee_id` and a list of **permissions** (e.g. `employees.read_all`, `salaries.write`, `insights.read`) |
| GET                 | `/lookups`                             | Countries (with currency), departments, job titles, exchange rates with `as_of`                                            |
| GET                 | `/employees`                           | Paginated list. Params: `q`, `country`, `department_id`, `job_title_id`, `status` (active / separated), `sort`, `direction`, `page`, `per_page` |
| GET                 | `/employees/export.csv`                | Same filters as the list, returns CSV (all matching rows, not one page)                                                    |
| POST                | `/employees`                           | Create, including the first employment (`hired_on`) and the initial salary (the first `salaries` row, effective from `hired_on`) |
| GET / PATCH         | `/employees/:id`                       | Show / update profile fields. **Salary is not accepted here.**                                                             |
| POST                | `/employees/:id/separation`            | Record a separation: `separated_on`, `separation_category`, optional `separation_reason`                                  |
| GET / POST          | `/employees/:id/salaries`              | Salary history / record a new salary with an effective date                                                                |
| GET                 | `/insights/countries`                  | Per-country min, max, avg, median, headcount (local + USD)                                                                 |
| GET                 | `/insights/countries/:code/job_titles` | Average salary per job title within a country                                                                              |
| GET                 | `/insights/departments`                | Headcount and total cost per department (USD)                                                                              |

Salaries get their own endpoint because a new salary is a business event with an effective date, not an ordinary field edit.

There is **no separate self-service API**. An employee viewing their own data calls the same `/employees/:id` and `/employees/:id/salaries` endpoints; the policy decides what they may see. One API, one set of tests, no duplicated logic.

## 6. Frontend design

- **Vite + React + TypeScript.** No Next.js: no SEO or server rendering is needed behind a login, and a static build keeps the single-container deploy simple.
- **Mantine** for components (tables, forms, modals, notifications) and **@mantine/charts** for the insights page.
- **TanStack Query** for server state (caching, loading and error states, invalidation after edits). No global state library: server state is the only shared state.
- **React Router** for pages. List filters live in the URL query string, so a filtered view can be bookmarked and the back button works.
- **API types are hand-written** TypeScript types in `api/`. The API is small, so OpenAPI code generation would cost more than it saves. Request specs on the backend pin down the JSON shape.
- A `401` from any request sends the user to the login page.
- **The UI checks permissions, never role names.** Routes, navigation items and action buttons declare the permission they need (`can("salaries.write")`). The backend decides which permissions a role has. Adding a role or changing what it may do needs no frontend change. The backend still enforces everything; the UI only hides what the user cannot use.

Feature-based structure:

```
frontend/src/
├── api/              fetch client, typed endpoints, error mapping
├── features/
│   ├── auth/         login page, session + permissions hook, route guard
│   ├── employees/    list, filters, detail, form, salary history, separate
│   ├── insights/     country stats, job-title drill-down, department cost
│   └── me/           "My profile": own details and salary history (reuses employees/ components)
├── components/       shared UI (money display, page layout, empty states)
└── lib/              formatting (currency, dates)
```

Pages: Login, Employees (list), Employee detail (profile + salary history + actions), New/Edit employee, Insights, My profile. After login, HR lands on Employees and an ordinary employee lands on My profile.

## 7. Seed data

- 10,000 employees across ~8 countries, ~8 departments and ~25 job titles.
- Realistic salaries: base band per job title × country cost-of-living factor × random variance. Pay should look plausible per country, not uniformly random.
- **Deterministic:** fixed random seed for both Ruby `Random` and Faker, so every run produces identical data.
- **Fast:** `insert_all` in batches, not 10,000 model saves. Target: under ~10 seconds.
- Some employees get extra `salaries` rows (raises) and ~5% are separated (mixed categories), so history and status filters have something to show.
- **Safe to re-run:** reference data (countries, rates, departments, job titles, HR user) is upserted. Employees are only generated when the table is empty. A separate `db:seed:reset`-style task wipes and regenerates on purpose.

## 8. Testing strategy

| Level                  | Tool                                 | What                                                                                                       |
| ---------------------- | ------------------------------------ | ---------------------------------------------------------------------------------------------------------- |
| Model specs            | RSpec                                | Validations, scopes, DB constraints                                                                        |
| Service specs          | RSpec                                | Business rules: latest `effective_on` decides the current salary, effective-date rules, currency/country match, separation rules |
| Query specs            | RSpec                                | Insight numbers checked against small, hand-built datasets with known min/max/avg/median                   |
| Policy specs           | RSpec                                | Each role × each action, and that the `employee` scope contains only the employee's own row               |
| Request specs          | RSpec                                | Status codes, JSON shape, auth required, an employee cannot read another employee (`404`) or insights (`403`), filters, CSV export |
| Component / hook tests | Vitest + React Testing Library + MSW | Forms show server errors next to fields, filters update the URL, tables render states                      |

Rules: no tests depend on the seed; dates are frozen with `travel_to` where "today" matters; factories build the minimum data; each spec runs in a rolled-back transaction. The whole suite should run in seconds. End-to-end browser tests are out of scope for v1; the video demo covers the full flow.

## 9. CI and delivery

- **GitHub Actions**, two jobs triggered on every push:
  - backend: Postgres service, `rubocop`, `brakeman` (static security scan), `bundler-audit` (known-vulnerable gems), `rspec`. `bin/ci` runs the same checks locally.
  - frontend: `eslint`, `prettier --check`, `tsc`, `vitest`, `vite build`
- **Dockerfile** (multi-stage): Node stage builds the SPA, Ruby stage copies `dist/` into `public/` and runs Rails with Puma.
- **Hosting:** one AWS Lightsail instance (2 GB RAM or more), deployed with Kamal (Rails 8 default). kamal-proxy serves the app on our own domain with automatic Let's Encrypt TLS. PostgreSQL runs as a Kamal accessory (container with a persistent volume) on the same instance. Migrations run on every deploy; the seed runs on deploy too and is safe to repeat (section 7). Rails' built-in `/up` endpoint is the health check.
- **Hosting trade-offs:** Postgres on the instance is cheaper and simpler than Lightsail's managed database, but backups are our job (a nightly `pg_dump`). For v1 a single instance is enough; moving to a managed database later means changing only `DATABASE_URL`.

## 10. Performance

10,000 rows is small for PostgreSQL. The risks are N+1 queries and doing aggregation in Ruby, not data volume.

- Aggregations in SQL. Lists `includes` their lookup associations to avoid N+1 queries.
- Indexes as listed in section 3. Trigram index for name search, a btree index on `(full_name, id)` for sorting by name. The salary sort orders by a USD value computed across a join, which no index can serve; over 10,000 rows that sort is cheap.
- Pagination capped at 100 rows per page.
- No caching layer in v1. Measure first; insight queries over 10k rows are expected to take a few milliseconds.

## 11. Key decisions

| Decision                 | Chosen                                | Alternatives considered      | Why                                                                                     |
| ------------------------ | ------------------------------------- | ---------------------------- | --------------------------------------------------------------------------------------- |
| Database                 | PostgreSQL                            | SQLite                       | Native `percentile_cont` for medians, trigram search, matches production Rails practice |
| Salary history           | `salaries` table, current = latest `effective_on` | `audited` gem; current salary copied onto `employees` | One source of truth, queryable with SQL, easy to test. No copy to keep in sync. Audit blobs are hard to aggregate. |
| Deployment shape         | One container, SPA in Rails `public/` | Separate frontend host + API | One deploy, same origin: no CORS, simple cookie auth                                    |
| Authentication           | Rails 8 built-in sessions, cookie     | JWT, Devise                  | Simplest secure option for a same-origin SPA. Sessions live in the DB, so logout and separation really revoke them (JWTs cannot be revoked without a denylist). Devise adds features (confirmable, lockable) not needed yet. |
| Login identity           | `users` belongs to `employees`        | Separate users with their own name and email | The HR Manager is an employee too. One record per person; giving everyone a login is just adding `users` rows |
| Authorization            | Pundit policies + scopes from day one | `if current_user.hr?` checks in controllers | One place per resource for "who can do what"; new roles change policies, not controllers or queries |
| Departments / job titles | Lookup tables                         | Free-text columns            | Consistent grouping in insights, clean filters                                          |
| Frontend framework       | Vite + React                          | Next.js                      | No SSR/SEO need; static build fits the single-container deploy                          |
| Server state             | TanStack Query                        | Redux, plain `useEffect`     | Caching and invalidation without hand-written boilerplate                               |
| Future-dated raises      | Not allowed in v1                     | Scheduled changes + job      | "Current = latest `effective_on`" stays true without filtering by today's date or a background job |
| Schema dump format       | `db/structure.sql` (primary DB only)  | `schema.rb`; `scenic` gem    | `schema.rb` cannot store the `current_salaries` view. The SQL dump is built into Rails, so no extra gem. Solid Cache/Queue/Cable keep their `schema.rb` files |

## 12. Extension points

v1 builds only what the requirements ask for, but the seams for the usual next HRMS features are already in place. For each likely request, this is what would change, and what would not.

| If ACME asks for… | What changes | What stays as is |
| --- | --- | --- |
| **Every employee can log in** and see their own data | Create `users` rows (role `employee`) for everyone, plus an invite / set-password email flow | Policies, API, "My profile" page: already built and tested |
| **Line managers see their team** | Add `employees.manager_id`. Add a `manager` scope rule (direct reports, or the whole tree via a recursive CTE) and the permissions it grants | Controllers, query objects, insights and export: they already run on the policy scope |
| **HR per country or region** | Add `hr_assignments (user_id, country_code)`; the HR scope filters by assigned countries | Same as above: every list and insight narrows automatically |
| **One person with several roles** (HR and also a manager) | Replace `users.role` with a `user_roles` table; policies check "has role" | The permissions sent to the UI; the frontend is unaffected |
| **Salary changes need approval** | Add `status` (proposed / approved) and `approved_by_id` to `salaries`; the `current_salaries` view counts only approved rows | Every reader of "current salary": it is defined only in the view |
| **HR must not change their own salary** | One rule in `SalaryPolicy#create?` | Everything else |
| **Scheduled future raises** | Drop the "not in the future" validation; add `WHERE effective_on <= CURRENT_DATE` to the view | Every reader of "current salary" |
| **Excel / CSV import** | `Employees::Import` service that runs each row through the existing `Employees::Create` and `Salaries::Record`, in a background job (Solid Queue, built into Rails 8), with a per-row error report | Validation and business rules: reused, not duplicated |
| **Re-hiring** a former employee | `Employments::Rehire` service and endpoint that insert a new open `employments` row; the salary rule already checks against the current `hired_on` | Employee record, employee code, login, salary history, the `current_employments` view |
| **Full and final settlement** (FnF) | A `settlements` table linked to the `employments` row it closes (dues, leave encashment, status) | Separation recording; settlement is payroll-adjacent, so it follows a separation rather than replacing it |
| **Full audit trail** of profile edits | An `audit_events` table written by the services (who, what, before / after) | Salary history already records who entered each salary |
| **Single sign-on** (Google, Okta) | OmniAuth strategy that finds the user by employee email and creates the same DB session | Sessions, policies, frontend |
| **Historical exchange rates** | Key `exchange_rates` by `(currency_code, as_of)` and convert using the rate on the date in question | Salaries stay in local currency, so no stored data needs rewriting |
| **Bonuses, allowances, equity** | A `compensation_type` on `salaries` (or a sibling table); the view and insights filter by type | Base salary behaviour |
| **Much more data** (100k+ employees) | Turn `current_salaries` into a materialized view refreshed on write; add cached insight summaries | API and UI contracts |
| **Several companies** (multi-tenant) | `organization_id` on top-level tables plus a tenant scope. The largest change on this list, but it follows the same "everything runs on a scope" rule | Layering and folder structure |
