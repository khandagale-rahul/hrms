# Clarifications

Questions sent to the stakeholder, with the default I build on until I hear back.

## Round 1 (sent)

1. **"How the org pays people":** which questions should the HR Manager be able to answer (e.g. min/max/average salary by country, job title, department)?
2. **Multiple countries and currencies:** store salaries in local currency? Is converting to one currency with fixed exchange rates OK (no live rates API)?
3. **Employee data:** is a basic set of fields enough (full name, job title, department, country, salary, currency, hire date)? Is current salary enough, or is salary history expected?
4. **Users and access:** is a single HR Manager login enough, or are roles and permissions expected?
5. **Excel import:** is a CSV/Excel import expected, or can it be deliberately left out?

## Round 2 (follow-up)

Each question states the default I will build on unless told otherwise.

1. **Salary basis:** I'll treat salary as *annual gross base salary* in local currency, excluding bonuses, benefits and equity. Is that right?
2. **Employees who leave:** I plan to mark leavers as *terminated* (with a termination date) instead of deleting them, and count only active employees in insights. Does that match how HR works today?
3. **Identifiers:** I'll add an *employee ID* and *email* to each employee, both unique. Does HR already use an employee ID in the Excel sheets that I should match?
4. **Export:** I plan to include a *CSV export* of any filtered employee list, so HR can still use Excel when needed, while import stays out of v1. Is that useful?
5. **Reporting currency:** I'll use *USD* as the single comparison currency, with fixed rates shown with their "as of" date. Is another currency preferred?
