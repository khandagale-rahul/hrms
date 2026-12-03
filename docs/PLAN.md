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
| 6   | Employees + salaries + `current_salaries` view, business rules                                                                       | todo   |
| 7   | Auth (users belong to employees, sessions, cookie) + Pundit policies and scopes                                                      | todo   |
| 8   | Employees API: list / search / filter / sort / paginate, show, create, update, terminate; salaries endpoints; CSV export; `/lookups` | todo   |
| 9   | Insights queries + endpoints                                                                                                         | todo   |
| 10  | Seed: 10,000 deterministic employees, HR + demo employee logins                                                                      | todo   |
| 11  | Frontend: login, layout, employees list, detail, forms, salary history, terminate                                                    | todo   |
| 12  | Frontend: insights page, My profile                                                                                                  | todo   |
| 13  | Dockerfile, SPA fallback route, Kamal deploy to AWS Lightsail with own domain + TLS                                                  | todo   |
| 14  | Finish: README (setup, run, test, deploy, demo link), AI_USAGE.md, performance notes, video demo                                     | todo   |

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
