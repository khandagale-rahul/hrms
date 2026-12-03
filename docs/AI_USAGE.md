# AI Usage

## Tools and setup

- Claude Code (CLI), with [CLAUDE.md](../CLAUDE.md) as the working agreement: test first, small steps, docs are the source of truth.
- I run all generators and make every commit. The AI gives commands and code; I review every change.
- One fresh Claude Code session per milestone. A short context keeps the AI focused and less likely to make things up; each session starts from [PLAN.md](PLAN.md), which records where work stands.

## How I used it

- **Requirements:** I wrote the first draft and clarifying questions; AI helped refine them.
- **Architecture:** AI drafted ARCHITECTURE.md; I reviewed and changed the data model.
- **Backend setup:** AI suggested gems and test config, writing a failing spec before each change.

## Corrections

- **Salary history:** AI proposed a `salary_changes` table with `previous_amount` / `new_amount`. Changed to a plain `salaries` table; the latest `effective_on` is the current salary.
- **Logins:** AI designed logins for HR only. Changed so users belong to employees, so every employee can log in later without schema changes.
- **Commit plan:** AI suggested copying files to stage earlier doc versions. Dropped it for a simple history.
- **Ruby version:** AI "corrected" `.ruby-version` from 4.0.10 to 4.0.1 because that was the locally installed Ruby, assuming a generator bug. 4.0.10 is the latest release, so I kept it and upgraded my local Ruby instead.
- **Leavers:** AI modelled leaving as `status` (active / terminated) on `employees`. I asked for separation categories (resigned, deceased, absconded, ...) and support for rejoining. Changed to an `employments` table: one row per period of employment, with the separation on it; the employee record and login stay the same across periods.
- **Create employee service:** I spotted that a failed write inside the transaction would surface as a 500. Changed so it rolls back and returns field errors (422), including a duplicate email saved by a concurrent request.
- **Policies ahead of features:** AI wrote all three Pundit policies, then a `User#can?` helper, before any endpoint used them. I decided each policy lands with the endpoint that needs it, like the services, so every rule is tested through a real feature and nothing sits unused.

## What I did not delegate

Requirements draft, tech stack and deploy choices, generators, commits, secrets, final review.

## Prompt log

Selected prompts: [ai-prompts/PROMPT_LOG.md](ai-prompts/PROMPT_LOG.md).
