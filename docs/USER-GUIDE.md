# ACP Enhanced: User Guide

How to get the most from ACP Enhanced in everyday work. New here? Do the [Quick Start](QUICK-START.md) first. Texts you can copy are in [Templates](TEMPLATES.md).

In the flowcharts, blue boxes are commands you type and yellow boxes are your decisions.

**In this guide**

1. [How it works](#1-how-it-works)
2. [Which command do I need?](#2-which-command-do-i-need)
3. [Your working day](#3-your-working-day)
4. [Scenario: a new feature](#4-scenario-a-new-feature)
5. [Scenario: a bug](#5-scenario-a-bug)
6. [Letting the agent work alone](#6-letting-the-agent-work-alone)
7. [Memory: teaching the agent](#7-memory-teaching-the-agent)
8. [Checking quality and safety](#8-checking-quality-and-safety)
9. [Scenario: releasing](#9-scenario-releasing)
10. [Working with others](#10-working-with-others)
11. [Updating and adjusting ACP](#11-updating-and-adjusting-acp)
12. [Troubleshooting](#12-troubleshooting)
13. [Command reference](#13-command-reference)

## 1. How it works

An AI agent forgets everything when a chat ends. ACP Enhanced keeps what matters in files inside your project, and gives the agent written instructions for common jobs.

- **A command is a document.** When you type `/acp-plan`, the agent reads `agent/commands/acp.plan.md` and follows its steps. You can open the file to see exactly what will happen.
- **The plan is a file.** `agent/progress.yaml` lists goals (*milestones*) and steps (*tasks*), and which are finished.
- **The memory is a set of files.** They record past sessions, corrections and decisions.

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart LR
    You([You]) -->|type a command| Agent[AI agent]
    Agent -->|follows| Cmd["agent/commands<br/>instructions"]
    Agent <-->|reads and updates| Plan["agent/progress.yaml<br/>the plan"]
    Agent <-->|reads and updates| Mem["agent/memory<br/>what it learned"]
    Agent -->|writes| Code[Your code]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
```

**What ACP does not do.** The agent is still an AI: it can misread an instruction or make a mistake. ACP makes its work visible and repeatable; it does not replace your review.

### The files worth knowing

| File or folder | What it holds | Who edits it |
|---|---|---|
| `agent/core/identity.yml` | What the project is | You, once |
| `AGENTS.md` | How the agent starts, and `Who You Are` | You, only that one section |
| `agent/progress.yaml` | Milestones, tasks, next steps | The commands |
| `agent/milestones/`, `agent/tasks/` | Details of each goal and step | The commands; you review |
| `agent/memory/sessions.md` | What happened in earlier chats | `/acp-commit` |
| `agent/memory/lessons.md` | Corrections you gave | The agent, when you correct it |
| `agent/memory/decisions.md` | Choices that should stay made | `/acp-decide` |
| `agent/design/`, `agent/patterns/` | Designs and proven solutions | The commands; you review |

`CLAUDE.md` and `.github/copilot-instructions.md` are copies of `AGENTS.md`. Edit only `AGENTS.md`; the copies are updated when you commit it.

## 2. Which command do I need?

You can do most work with seven commands: `/acp-init`, `/acp-plan`, `/acp-proceed`, `/git-commit`, `/acp-status`, `/acp-review` and `/acp-commit`.

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    S([What do you want to do?]) --> A{{"Start or continue?"}}
    A -- "Start a chat" --> A1["/acp-init"]
    A -- "Continue the next task" --> A2["/acp-resume"]
    S --> B{{"Something new?"}}
    B -- "The idea is clear" --> B1["/acp-plan"]
    B -- "The idea is vague" --> B2["/acp-clarification-create -i"]
    B2 --> B1
    S --> C{{"Work on the plan?"}}
    C -- "One task" --> C1["/acp-proceed"]
    C -- "Whole milestone" --> C2["/acp-proceed --complete"]
    S --> D{{"Understand or check?"}}
    D -- "Where are we?" --> D1["/acp-status"]
    D -- "How does this work?" --> D2["/acp-audit"]
    D -- "Is the code good?" --> D3["/acp-review"]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class A,B,C,D ask
    class A1,A2,B1,B2,C1,C2,D1,D2,D3 cmd
```

Not sure? `/acp-help` lists every command, and `/acp-help plan` explains one of them.

## 3. Your working day

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Open a new chat]) --> B{{"Do you know the next step?"}}
    B -- Yes --> C["/acp-resume<br/>starts the next task"]
    B -- "Not sure" --> D["/acp-init<br/>reads and suggests"]
    D --> E["/acp-proceed"]
    C --> F[Look at the result]
    E --> F
    F --> G{{"Correct?"}}
    G -- No --> H[Correct it: say 'log this']
    H --> F
    G -- Yes --> I["/git-commit"]
    I --> J{{"More time?"}}
    J -- Yes --> E
    J -- No --> K["/acp-commit, then git push"]
    K --> L([Close the chat])
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class B,G,J ask
    class C,D,E,I,K cmd
```

**Habits that make the biggest difference**

- **End with `/acp-commit`.** It is what the next chat starts from. In a long chat, run it after each finished milestone too: if the chat fills up and stops, anything not yet saved is lost.
- **One subject per chat.** Start a new chat for new work. A fresh chat with good notes beats a long, crowded one.
- **Do one task at a time** until you trust the plan.
- **Correct early and plainly.** Say what is wrong, what is right, and "log this".

`/acp-init --quick` starts faster by skipping the check for updates, the code review and the documentation check. Use it when you were working on the project earlier the same day.

## 4. Scenario: a new feature

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([An idea]) --> B{{"Is the result clear?"}}
    B -- No --> C["/acp-clarification-create -i"]
    C --> D
    B -- Yes --> D{{"Longer than a day?"}}
    D -- No --> F["/acp-plan new feature: ..."]
    D -- Yes --> E[Fill in the feature brief]
    E --> E2["/acp-plan --draft ..."]
    F --> G[Read the plan]
    E2 --> G
    G --> H{{"Plan OK?"}}
    H -- No --> I[Ask for changes]
    I --> G
    H -- Yes --> J{{"Risky or large?"}}
    J -- Yes --> K["/acp-audit --pre-impl M3"]
    K --> L["/acp-proceed, task by task"]
    J -- No --> L
    L --> M["/acp-review src/"]
    M --> N([Ready to release])
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class B,D,H,J ask
    class C,F,E2,K,L,M cmd
```

1. **Describe the result, not the code.** "Families can plan the week's meals" is better than "add a table called meal_plan". The [feature brief](TEMPLATES.md#4-feature-brief) asks the right questions.
2. **Run `/acp-plan`.** It creates a milestone, its tasks and the entries in `agent/progress.yaml`, and then commits those planning files. Add `--no-commit` to look at them first.
3. **Review the plan** with the [checklist](TEMPLATES.md#8-plan-review-checklist). This is the cheapest moment to change your mind.
4. **For large or risky work,** run `/acp-audit --pre-impl` with the milestone's number. It compares the plan with the real code before anything is built.
5. **Build with `/acp-proceed`,** one task at a time.

## 5. Scenario: a bug

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Something is broken]) --> B[Write what you did,<br/>expected and saw]
    B --> C{{"Do you know the cause?"}}
    C -- No --> D["/acp-audit the problem"]
    D --> E[Agree on the cause]
    C -- Yes --> E
    E --> F{{"Longer than half a day?"}}
    F -- Yes --> G["/acp-plan fix: ..."]
    G --> H["/acp-proceed"]
    F -- No --> I[Ask for the fix and a test]
    H --> J{{"Does the new test prove it?"}}
    I --> J
    J -- No --> E
    J -- Yes --> K["/git-commit"]
    K --> L{{"Could it happen again?"}}
    L -- Yes --> M[Say: log this lesson]
    L -- No --> N([Done])
    M --> N
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class C,F,J,L ask
    class D,G,H,K cmd
```

Small fixes do not need a plan. Use the [bug report template](TEMPLATES.md#5-bug-report), and always ask for a test that fails without the fix. That is the best protection against the bug coming back.

## 6. Letting the agent work alone

| Command | What happens |
|---|---|
| `/acp-proceed` | One task, then it reports |
| `/acp-proceed --dry-run` | Shows which tasks it would do, changes nothing |
| `/acp-proceed --complete` | Asks once, then does every task left in the milestone, with a commit after each |
| `/acp-proceed --complete --yes` | The same, without asking first |

Work up to `--complete` in that order. It suits a milestone when you have reviewed every task, the project has tests, you are on a working branch, and nothing in the plan needs a payment, a password or an approval.

**Stay in control:** because every task has its own commit, you can undo one without losing the rest. Read the commits before you merge them.

## 7. Memory: teaching the agent

| What you want it to remember | What to do | Where it goes |
|---|---|---|
| What we did today | `/acp-commit` | `agent/memory/sessions.md` |
| "Never do that again" | Correct it and say "log this" | `agent/memory/lessons.md` |
| "We chose this, stop asking" | `/acp-decide` | `agent/memory/decisions.md` |
| "This solution works well" | `/acp-pattern-create` | `agent/patterns/` |
| "Always read this file first" | `/acp-index add path/to/file` | `agent/index/` |

The agent should log a correction by itself. Saying "log this" makes sure, and it takes two words.

Once a month, run `/acp-memory-sync`. It shortens old notes and points out ones that may be out of date.

**Do not store secrets.** These files are part of your project and end up in Git. Never put passwords, keys or customer data in them.

## 8. Checking quality and safety

| Question | Command |
|---|---|
| Is this code well made and secure? | `/acp-review src/` |
| Can I trust this code? Hidden characters, suspicious downloads, altered files | `/acp-integrity src/` |
| Do the plan and documents agree with each other? | `/acp-validate` |
| Do the documents still match the code? | `/acp-sync` |
| How does this part work, and what are its weak points? | `/acp-audit <subject>` |
| Will the automatic checks pass? | `/acp-ci` |

- **Name your code folder** if it is not called `src/`, as in `/acp-review app/`. Without a name, the review takes `src/`, or else your whole project without ACP's own files.
- `/acp-review --diff` looks only at files changed since the last commit. Use it often; do the full review before a release.
- **Part of each check is done by scripts, part by the agent.** The script part gives the same answer every time. Treat the agent's part as advice from a careful colleague.
- `/acp-ci` in your own project runs ACP's security and quality scans and skips the steps that only exist in the ACP repository. It does not run your project's own tests; run those separately.

## 9. Scenario: releasing

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Milestone finished]) --> B["/acp-status<br/>all tasks completed?"]
    B --> C["Your own tests, /acp-review<br/>and /acp-integrity"]
    C --> D{{"Critical or high findings?"}}
    D -- Yes --> E[Fix them]
    E --> C
    D -- No --> F["/acp-sync<br/>documents match the code"]
    F --> G["/acp-pr<br/>open a pull request"]
    G --> H{{"Checks pass, person approves?"}}
    H -- No --> E
    H -- Yes --> I[Merge and release]
    I --> J["/acp-commit"]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class D,H ask
    class B,C,F,G,J cmd
```

`/acp-pr` opens a pull request into your working branch after running the local checks. It needs the GitHub command line tool, `gh`. It uses the branch names from `git_workflow` in `agent/core/identity.yml`, and assumes the working branch is `develop` if you left that out. It never merges: that stays your decision.

The [release checklist](TEMPLATES.md#10-release-checklist) covers the rest.

## 10. Working with others

### Handing work to a person or another AI tool

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([You need to hand over]) --> B["/git-commit and /acp-commit"]
    B --> C["git push"]
    C --> D["/acp-handoff --mode executor --to human"]
    D --> E{{"Same computer?"}}
    E -- Yes --> F["Other tool: /acp-receive"]
    E -- No --> G[Commit and push<br/>the handoff file]
    G --> H[Colleague pulls the branch]
    H --> I["/acp-receive path/to/file"]
    F --> J[It checks the branch and<br/>shows the checklist]
    I --> J
    J --> K["/acp-proceed"]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class E ask
    class B,D,F,I,K cmd
```

### What your team shares

| Shared through Git | Stays on your computer |
|---|---|
| The plan, tasks, milestones and designs | Reports and feedback |
| Memory: sessions, lessons, decisions | Drafts and clarifications |
| Handoffs: `agent/reports/handoff-*.md` | Your notes about running chats |
| Project preferences: `agent/preferences/*.default.yaml` | Your own preferences, set with `--user` |
| ACP itself, so everyone has the same version | |

Handoffs become part of the project's history, so never put passwords, keys or customer data in them.

**Projects set up before v6.44.0** keep handoffs and project preferences local, because an update must not publish files you kept private. To share them, look through the existing files first. Then make sure `agent/.gitignore` contains these lines, in this order:

```text
preferences/*
!preferences/*.default.yaml
reports/**
!reports/handoff-*.md
reports/HANDOFF-LATEST.md
```

If it has a line `reports/`, replace that line. To keep everything local instead, add the comment `# handoff- files stay local`, and updates stop reminding you.

### Two chats at once

Give each chat its own branch and its own task. If you often do this, install the optional `/acp-sessions` command (see [optional commands](#optional-commands)); it shows what each chat is working on.

### Reports for people outside the team

`/acp-stakeholder-report` writes one page in plain language: progress, risks and decisions needed. `/acp-report` is the detailed version for the team.

## 11. Updating and adjusting ACP

### Updating

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([New version available]) --> B[Commit your work]
    B --> C{{"Your version?"}}
    C -- "v6.40.0 or older" --> D[Run the installer once]
    C -- "v6.41.0 or newer" --> E["Preview: /acp-version-update --diff"]
    E --> F["/acp-version-update"]
    F --> G{{"From v6.43.5 or older?"}}
    G -- Yes --> H[Run it a second time]
    G -- No --> I
    H --> I[Look at the changes: git diff]
    D --> I
    I --> J[Commit]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class C,G ask
    class E,F cmd
```

`/acp-version-check` shows your version. The installer is:

```bash
curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/agent/scripts/acp.install.sh | bash
```

An update replaces ACP's own commands and scripts. Your plan, memory, project identity and `Who You Are` text are kept. **Do not edit files named `acp.*` in `agent/commands/`,** because an update replaces them; use `/acp-command-create` to make your own command instead.

### Preferences

| Setting | Values | Default |
|---|---|---|
| `plan.draft.create_mode`: how planning collects your ideas | `structured`, `unstructured`, `guided`, `contextual` | `structured` |
| `task.create.granularity`: target hours per task | 1 to 8 | 3 |
| `git.auto_commit.enabled`: commit after each single task | `true`, `false` | `false` |
| `output.verbosity.level`: how much it reports | `quiet`, `normal`, `verbose` | `normal` |

```text
/acp-preferences-set acp plan.draft.create_mode guided --user
/acp-preferences-show acp
```

With `--user`, the setting applies to all your projects, for you only. Without it, it applies to this project and is shared with your team through Git.

### Usage advice

`/acp-insights` looks at how you use ACP and suggests commands that would help. The first time, it asks for permission to read your local Claude Code history. It shows only command names, options, counts and dates. If you say no, it bases its advice on your project files only.

### Optional commands

Eight commands for managing several projects and chats are not installed by default. Add them with:

```text
/acp-version-update --experimental
```

### A dashboard

`/acp-visualize` shows your plan in the browser. It needs the separate [ACP Enhanced Visual](https://github.com/ssucipto/ACPEnhanced-Visual) project and Node.js; the command tells you how to install it.

### Routing work to cheaper models

`/acp-route "task"` suggests which kind of AI model suits a task, using the rules in `agent/routing/taxonomy.yml`. You then pick the model in your tool. Sending tasks to models automatically (`/acp-dispatch`) is an advanced feature: it needs extra tools from the ACP Enhanced repository that the normal installation does not include.

## 12. Troubleshooting

| Problem | Cause | What to do |
|---|---|---|
| `/acp-` commands do not appear | The tool has not reloaded | Restart it or start a new chat |
| Copilot shows no commands | They are not created by default | Run the command below this table |
| "`progress.yaml` not found" | The project was set up before v6.44.0 | `/acp-version-update` creates it, or copy the [template](TEMPLATES.md#2-progress-file) |
| The agent stops: "production branch" | Branch protection is working | `git switch develop` |
| The agent ignores the steps of a command | The chat is long and crowded | `/acp-commit`, then a new chat |
| It repeats an old mistake | The correction was not logged | Correct it again and say "log this" |
| The plan shows the wrong status | Work was done outside ACP | `/acp-update`, then `/acp-validate` |
| The chat ended before `/acp-commit` | The chat was full or closed | New chat: "Read the last commits and write the missing session entry", then `/acp-commit` |
| The dashboard leaves out a milestone | An entry is missing `priority` or has an unknown status | The dashboard names the entry; compare it with the [template](TEMPLATES.md#2-progress-file) |

**Create the Copilot commands** in a project that already has ACP:

```bash
bash agent/scripts/acp.install.sh --yes --generate-prompts
```

### Windows line endings

The message `$'\r': command not found` means Git changed the line endings when the project was cloned. ACP v6.43.6 and later prevents it. Update ACP, commit, push, and then clone the project again.

### Still stuck?

`/acp-feedback` writes a clear problem report to `agent/feedback/`. Attach it to a [new issue](https://github.com/ssucipto/acp-enhanced/issues), after checking that it contains nothing private.

## 13. Command reference

The commands you are most likely to use. `/acp-help` shows them all.

| Command | What it does |
|---|---|
| **Start and finish** | |
| `/acp-init` | Read the project and suggest what to do next |
| `/acp-resume` | Read the project and start the next task |
| `/acp-status` | Show progress, without changing anything |
| `/acp-commit` | Save the session to memory |
| **Plan** | |
| `/acp-clarification-create` | Ask you questions about an unclear idea |
| `/acp-plan` | Create a milestone and its tasks |
| `/acp-task-create` | Add one task |
| `/acp-design-create` | Write a design document |
| `/acp-spec` | Write a detailed specification |
| **Build** | |
| `/acp-proceed` | Do the next task, or the whole milestone |
| `/git-commit` | Commit with a change log entry and version number |
| `/acp-pr` | Run the checks and open a pull request |
| **Check** | |
| `/acp-review` | Code quality and security |
| `/acp-integrity` | Trustworthiness of the code |
| `/acp-audit` | Investigate one subject in depth |
| `/acp-validate` | Consistency of plan and documents |
| `/acp-sync` | Documents compared with the code |
| `/acp-ci` | Automatic checks, on your computer |
| **Remember** | |
| `/acp-decide` | Record a decision |
| `/acp-pattern-create` | Record a proven solution |
| `/acp-memory-sync` | Monthly clean-up |
| **Share** | |
| `/acp-handoff`, `/acp-receive` | Give work to someone else, and take it over |
| `/acp-report`, `/acp-stakeholder-report` | Report for the team, or for management |
| **Maintain** | |
| `/acp-version-check`, `/acp-version-update` | Show the version, and update |
| `/acp-insights` | Advice based on how you use ACP |
| `/acp-package-search`, `/acp-package-install` | Find and add extra commands |
