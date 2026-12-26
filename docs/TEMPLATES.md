# ACP Enhanced: Templates

Copy a template, then replace the example text with your own. Lines you do not need can be removed.

| Template | Use it when |
|---|---|
| [1. Project identity](#1-project-identity) | Setting up a project |
| [2. Progress file](#2-progress-file) | Setting up a project |
| [3. Who You Are](#3-who-you-are) | Setting up a project |
| [4. Feature brief](#4-feature-brief) | Before `/acp-plan` for anything larger than a day |
| [5. Bug report](#5-bug-report) | Asking the agent to fix something |
| [6. Correction](#6-correction) | The agent got something wrong |
| [7. Decision](#7-decision) | You chose between options and want it to stay decided |
| [8. Plan review checklist](#8-plan-review-checklist) | After `/acp-plan`, before `/acp-proceed` |
| [9. Session checklist](#9-session-checklist) | Every day |
| [10. Release checklist](#10-release-checklist) | Before users get the change |
| [11. Handoff message](#11-handoff-message) | Someone else, or another tool, continues the work |
| [12. Ready-made requests](#12-ready-made-requests) | You know what you want but not how to ask |
| [13. Definition of done](#13-definition-of-done) | Before you merge any change |

ACP also ships longer templates for designs, specifications, tasks and patterns inside `agent/`. The commands fill those in for you.

## 1. Project identity

File: `agent/core/identity.yml`

```yaml
project: recipe-box
type: web-app
description: >
  A website where families save recipes and plan the week's meals.

stack:
  - primary: TypeScript
  - framework: React
  - backend: PostgreSQL
  - deployment: Vercel

team: small-team
priorities:
  - correctness
  - code-quality
  - accessibility

repo: github.com/YOUR_USERNAME/recipe-box

git_workflow:
  default_working_branch: develop
  production_branch: main
  branch_model: gitflow-lite
```

With the last block, the agent refuses to start work while you are on the production branch. Leave it out if you work on a single branch. Do not add dates or task numbers to this file.

## 2. Progress file

File: `agent/progress.yaml`. Setup creates it, and the commands update it. Use this text only if the file is missing or damaged.

```yaml
project:
  name: recipe-box
  version: 0.1.0
  started: 2026-01-15
  status: in_progress
  current_milestone: M1
  description: Families save recipes and plan the week's meals.

milestones:
  M1:
    name: First release
    priority: 0
    status: not_started
    progress: 0
    started: null
    completed: null
    estimated_weeks: 2
    tasks_completed: 0
    tasks_total: 0
    notes: Placeholder. Replace it when planning the first milestone.

tasks: {}

recent_work: []

next_steps:
  - Plan the first milestone with /acp-plan.

notes: []

current_blockers: []
```

## 3. Who You Are

File: `AGENTS.md`, in the section `## Who You Are`. Your text is kept when you update ACP from v6.41.0 or later.

```text
This project is Recipe Box, a website where families save recipes and plan
the week's meals. The main users are parents on their phones, so speed and
large touch targets matter more than advanced features. We are a team of two
and prefer simple, well-tested code over clever code.
```

## 4. Feature brief

Save it as `agent/drafts/my-feature.md`, then run `/acp-plan --draft agent/drafts/my-feature.md`. Files in `agent/drafts/` stay on your computer; Git ignores them.

```markdown
# Feature: Weekly meal plan

## The problem
Families choose dinner at the last minute and forget ingredients.

## Who it is for
Parents who already have at least five saved recipes.

## What should be possible afterwards
- Drag a recipe onto a day of the week.
- See the shopping list for the whole week.

## Not included
- Sharing a plan with other families.
- Ordering groceries online.

## Rules and limits
- Must work on a phone with one hand.
- No new paid services.

## How we will know it works
- A new user can plan a week in under three minutes.
- The shopping list adds up equal ingredients.

## Open questions
- Should a week start on Monday or Sunday?
```

## 5. Bug report

```text
Please find and fix this bug.

What I did: opened a recipe with no photo on an iPhone.
What I expected: a grey placeholder picture.
What happened: a blank page.
Since when: after yesterday's update.
Must not change: how recipes with photos look.

First show me the cause. Then fix it, and add a test that fails without the fix.
```

## 6. Correction

Say it as soon as you notice. The agent records it in `agent/memory/lessons.md` and uses it next time.

```text
That is wrong: prices are stored in cents, not in dollars.
Always convert only when showing them. Please fix it and log this correction.
```

## 7. Decision

```text
/acp-decide Use PostgreSQL for all stored data

Context: we need reliable reports across recipes and meal plans.
Options: PostgreSQL, Firebase, SQLite.
Decision: PostgreSQL, because the reports combine several tables.
Consequences: every environment needs a database server.
Reopen only if: hosting costs more than 50 dollars a month.
```

## 8. Plan review checklist

```markdown
- [ ] The goal is one I would explain to a user in one sentence.
- [ ] Every task has a result I can see or test.
- [ ] No task is larger than about half a day.
- [ ] The order makes sense; nothing depends on a later task.
- [ ] What is NOT included is written down.
- [ ] Tests are part of the tasks, not a separate task at the end.
- [ ] Nothing needs a password, payment or approval I have not arranged.
```

## 9. Session checklist

```markdown
Start
- [ ] I am on my working branch, not on the production branch.
- [ ] /acp-init (or /acp-resume to continue straight away)

During
- [ ] One task at a time, and I looked at each result.
- [ ] /git-commit after each finished task
- [ ] Corrections were logged; choices were recorded with /acp-decide

End
- [ ] /acp-commit
- [ ] git push
```

## 10. Release checklist

```markdown
- [ ] All tasks of the milestone are completed: /acp-status
- [ ] /acp-review src/ has no critical or high findings left open
- [ ] /acp-integrity src/ has no critical or high findings left open
- [ ] The project's own tests pass
- [ ] /acp-sync: the documentation matches the code
- [ ] The change log describes what users will notice
- [ ] The pull request was read by a person
- [ ] I know how to go back to the previous version
```

## 11. Handoff message

Run `/acp-handoff --mode executor --to human` (or `cursor`, `claude`) to create the full document. Send this short note with it:

```text
Handing over: Weekly meal plan (milestone M3)
Branch: feature/meal-plan
Done: tasks 12 to 15, all tests pass
Next: task 16, shopping list totals
Watch out for: ingredient units are not converted yet
Open question for you: does the week start on Monday or Sunday?
Document: attached. Load it with /acp-receive
```

## 12. Ready-made requests

| You want to | Type |
|---|---|
| Turn an idea into a plan | `/acp-plan new feature: ...` |
| Be asked questions first | `/acp-clarification-create -i "meal planning"` |
| See what would happen, without doing it | `/acp-proceed --dry-run` |
| Finish the whole milestone | `/acp-proceed --complete` |
| Understand unfamiliar code | `/acp-audit how payments work` |
| Check a plan before building it | `/acp-audit --pre-impl M3` |
| Check only what changed | `/acp-review --diff` |
| Tell a manager how it is going | `/acp-stakeholder-report` |
| Find out which commands would help you | `/acp-insights` |

## 13. Definition of done

Copy this into the pull request. ACP does not fill it in or check it for you.

```text
WHAT CHANGED
Task: task-___
In one sentence:

DOES IT WORK?
[ ] Acceptance criteria met: When I ___, I see ___
[ ] Our own tests pass
    Command:
    Result:
    Commit:
[ ] Bug fix: the new test fails without the fix and passes with it
[ ] I tried it myself on: ___ (device or browser)
[ ] The old behaviour around it still works. I checked: ___

IS IT SAFE?
[ ] /acp-review --diff: no critical or high findings left
[ ] No passwords, keys or customer data in the code or notes
[ ] High-risk area (money, login, permissions, personal data)?  yes / no
    If yes, approved by: ___
[ ] We can undo this by: ___

NOT CHECKED (say so honestly)
-
```

If the code changes after you filled this in, run the checks again.
