# Salary Management – Requirements (v1)

> Status: written before implementation. Items marked **(assumption)** are my defaults while clarifications are pending; they may change.

## 1. Goal

ACME's HR team manages salary data for **10,000 employees across multiple countries** in Excel. This is slow and error-prone, and simple questions about pay are hard to answer.

Goal: give the **HR Manager** one web application to **manage salary data** and **answer "how does the org pay people?"** in seconds instead of hours.

**Persona:** the HR Manager. Comfortable with Excel, not technical, works with the whole org's data.

## 2. Questions the HR Manager must be able to answer

1. What is the min / max / average / median salary **in a country**?
2. What is the average salary for a **job title in a country**?
3. How does pay compare **across countries**? (normalized to USD)
4. What is the headcount and total salary cost **by country and by department**?
5. Who is a specific employee, what are they paid, and how has their salary changed?

## 3. Assumptions

- Salary means **annual gross base salary** in the employee's local currency. Bonuses, benefits and equity are excluded. **(assumption)**
- Cross-country comparison uses **fixed exchange rates to USD**, stored with an "as of" date and shown in the UI. **(assumption)**
- The HR Manager is **also an employee**. Logins belong to employees and carry a role. **(assumption)**
- Insights count **active employees only**. Leavers are kept, not deleted. **(assumption)**

## 4. Scope – what I will build

| Area | Features |
|---|---|
| **Employees** | Server-side paginated list, search by name / employee ID, filter by country / department / job title / status, sort by salary or name. Create, view, edit, and **record a separation** (resigned, terminated, retired, deceased, absconded; no hard delete). |
| **Data per employee** | Employee ID, full name, email, job title, department, country, salary, currency, hire date, status (active / separated), separation date, category and reason. |
| **Salary history** | Every salary is a row in a `salaries` table (amount, currency, effective date). The row with the latest effective date is the current salary. Shown on the employee page. A plain table keeps history queryable with SQL. |
| **Insights** | Per-country stats (min, max, average, median, headcount), average salary by job title within a country, headcount and cost by department, cross-country comparison in USD. All aggregated in SQL. |
| **Export** | Download the current filtered employee list as **CSV**, so HR can still use Excel when they need to. |
| **Validation** | Required fields, unique employee ID and email, salary > 0, currency matches country, hire date not in the future, separation date on or after hire date and not in the future. Clear errors next to each field. |
| **Access** | Login with a role. **HR Manager:** full access. **Employee:** sees only their own profile and salary history ("My profile"). v1 seeds one HR Manager and one demo employee login; giving every employee a login is a data change, not a code change. |
| **Seed** | Script that creates **10,000 realistic employees** across several countries, departments and job titles. Deterministic (fixed random seed), fast (bulk insert). |

**Stack:** Ruby on Rails (API mode) + React (TypeScript) + PostgreSQL, in one monorepo.

## 5. Deliberately left out – and why

| Left out | Reason |
|---|---|
| **Logins for all 10,000 employees, and more roles** (line managers, HR per country, approvals) | The brief has one persona. The role and policy layer is in place, so each of these is a new rule or a data change, not a redesign (see ARCHITECTURE.md, extension points). |
| **Password reset by email** | Needs outbound email (SMTP, deliverability) for two seeded logins. Rails' generator provides it, so adding it back is small once everyone has a login. |
| **Employees editing their own data** | Self-service edits need approval rules HR hasn't asked for. v1 self-service is read-only. |
| **Excel / CSV import** | Valuable for migration, but needs row-level validation, error reports and duplicate handling. It deserves its own iteration. The seed script covers demo data; CSV export covers the "I still need Excel" case. |
| **Org-wide salary trend reports** (e.g. average raise per year) | The `salaries` table already stores the data. Building reports on it is the next step once HR confirms the need. |
| **Live exchange rates** | Adds an external dependency and makes numbers change between page loads. Fixed, dated rates are enough for comparison. |
| **Re-hiring a former employee** | Rare compared with the daily work in scope. Employment periods are already stored separately from the person, so rehire is a new service and button, not a data-model change. |
| **Payroll** (tax, payslips, bonuses, benefits, full and final settlement) | That is a payroll system, not salary management. |
| **Multi-company / multi-tenant** | Only ACME is in scope. |

## 6. Quality and non-functional goals

- **Performance:** list and insights endpoints respond in under ~300 ms with 10,000 employees. Indexes on country, department, job title and status.
- **Correctness:** money stored as `decimal`, never float. Amounts kept in local currency; converted only for comparison.
- **Tests:** fast, deterministic unit tests for models, services and insight queries (Rails), and for key components and hooks (React). Test-first where practical.
- **Maintainability:** business logic in services and query objects, not in controllers or components.
- **Delivery:** CI runs all tests on every push. Deployed app + video demo.

## 7. Success criteria

The HR Manager can find any employee, update a salary, record a leaver, export a list, and answer the five questions in section 2 **without opening Excel**.
