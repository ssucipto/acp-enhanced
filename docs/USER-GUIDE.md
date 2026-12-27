# ACP Enhanced: User Guide

How to get the most from ACP Enhanced in everyday work. New here? Do the [Quick Start](QUICK-START.md) first. Deciding whether to use it at all? Read the [Executive Summary](EXECUTIVE-SUMMARY.md). Texts you can copy are in [Templates](TEMPLATES.md).

Each workflow starts with when to use it, why, and an example, followed by its flowchart. In the flowcharts, blue boxes are commands you type and yellow boxes are your decisions.

**In this guide**

1. [How it works](#1-how-it-works)
2. [Which command do I need?](#2-which-command-do-i-need)
3. [Your working day](#3-your-working-day)
4. [Scenario: a project that already has code](#4-scenario-a-project-that-already-has-code)
5. [Scenario: a new feature](#5-scenario-a-new-feature)
6. [Scenario: a bug](#6-scenario-a-bug)
7. [Letting the agent work alone](#7-letting-the-agent-work-alone)
8. [Memory: teaching the agent](#8-memory-teaching-the-agent)
9. [Checking quality and safety](#9-checking-quality-and-safety)
10. [Scenario: releasing](#10-scenario-releasing)
11. [Working with others](#11-working-with-others)
12. [Updating and adjusting ACP](#12-updating-and-adjusting-acp)
13. [Troubleshooting](#13-troubleshooting)
14. [Command reference](#14-command-reference)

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

**What ACP does not do.** The agent is still an AI: it can misread an instruction or make a mistake. ACP makes its work visible and repeatable. It does not replace your review, and it does not prove that the software works: see [Making sure the software works](#making-sure-the-software-works).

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

Start from your situation:

| Your situation | Workflow | Why not just ask the agent? |
|---|---|---|
| You sit down to work | [Your working day](#3-your-working-day) | It would start without knowing what was done before |
| You add ACP to existing code | [A project that already has code](#4-scenario-a-project-that-already-has-code) | It would guess at choices you made long ago |
| You want something new | [A new feature](#5-scenario-a-new-feature) | It would build its own idea of what you meant |
| Something is broken | [A bug](#6-scenario-a-bug) | It may hide the symptom and leave the cause |
| The plan is good and long | [Letting the agent work alone](#7-letting-the-agent-work-alone) | Without tasks and commits you cannot undo one step |
| It repeats a mistake | [Memory](#8-memory-teaching-the-agent) | A correction in a chat ends with that chat |
| You want to trust the result | [Checking quality and safety](#9-checking-quality-and-safety) | "Is this good?" gives a different answer each time |
| Users will get it | [Releasing](#10-scenario-releasing) | One missed check reaches everyone |
| Someone else continues | [Working with others](#11-working-with-others) | They cannot see your chat |

**Very small changes need none of this.** To correct a typing error, just ask, check the result and commit.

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

**Twelve commands cover almost all daily work.** Learn these first and leave the rest for later:

| When | Command |
|---|---|
| Start of a session | `/acp-init` |
| Plan a milestone and its tasks | `/acp-plan` |
| Build the next task | `/acp-proceed` |
| See where you are | `/acp-status` |
| Check the quality of a change | `/acp-review --diff` |
| Run the scans and your own tests | `/acp-ci` |
| Open a pull request | `/acp-pr` |
| Investigate a problem in depth | `/acp-audit` |
| Record an important decision | `/acp-decide` |
| End of a session | `/acp-commit` |
| Pass work on, and take it over | `/acp-handoff`, `/acp-receive` |

Not sure? `/acp-help` lists every command, and `/acp-help plan` explains one of them.

## 3. Your working day

| About this workflow | |
|---|---|
| **When** | Every time you open a chat to work on the project |
| **Why** | The agent starts with what was done, decided and learned, and you end with that saved for next time |
| **Example** | On Friday you stop halfway through a feature. On Monday `/acp-resume` finds the next task, and you explain nothing again |
| **Skip it when** | You only have a quick question about the code |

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

## 4. Scenario: a project that already has code

| About this workflow | |
|---|---|
| **When** | You add ACP to a project that has been running for a while, or you take over code you do not know |
| **Why** | The agent cannot see which choices were made on purpose. Without that knowledge it adds a second way of doing something that already works |
| **Example** | Your shop stores prices in cents. Nobody wrote that down, so the agent adds a discount in euros and the totals are wrong. One recorded decision prevents it |

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Existing project]) --> B[Install ACP and describe<br/>the project]
    B --> C["/acp-init"]
    C --> D{{"Did it understand the project?"}}
    D -- No --> E[Correct the description<br/>in identity.yml and AGENTS.md]
    E --> C
    D -- Yes --> F["/acp-audit how the main parts<br/>work together"]
    F --> G["/acp-decide<br/>record the choices that must stay"]
    G --> H["/acp-index add<br/>the files it must always read"]
    H --> I[Do one small, safe task first]
    I --> J([Continue as on a normal day])
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class D ask
    class C,F,G,H cmd
```

1. **Install and describe** the project, as in the [Quick Start](QUICK-START.md). Your own code is not changed.
2. **Let it study before it builds.** `/acp-audit` writes a report about how a part works. Read it: mistakes in the report would have become mistakes in the code.
3. **Fill in your coding standards** in `agent/skills/project.md`. `/acp-init` can propose them from your code; you approve each one.
4. **Record three to five decisions** with `/acp-decide`. Choose the ones a newcomer would get wrong.
5. **Begin with a small task** that is easy to check. It shows whether the agent has understood the project.

## 5. Scenario: a new feature

| About this workflow | |
|---|---|
| **When** | You want something new that takes more than an hour or two |
| **Why** | A plan can be changed in minutes. Finished code that solves the wrong problem has to be built again |
| **Example** | You ask for "a weekly meal planner". The questions show that you meant families who share one list, not single users. That changes the design, and nothing has been built yet |
| **Skip it when** | The change is small and obvious, such as a new label on a button |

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

## 6. Scenario: a bug

| About this workflow | |
|---|---|
| **When** | Something worked before, or does not do what it should |
| **Why** | A quick repair often hides the symptom. Finding the cause first, and proving the fix with a test, stops the bug from coming back |
| **Example** | The total is sometimes one cent wrong. Rounding the display hides it. The audit finds that tax is rounded twice, and a test now guards it |
| **Skip it when** | The cause is plain to see, such as a typing error |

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

### When it is urgent

Use this when users cannot work and waiting for the next release is not an option. The aim is the smallest safe change, and not losing it afterwards.

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Users cannot work]) --> B{{"Can you go back to<br/>the last good version?"}}
    B -- Yes --> C[Go back first, then<br/>repair it calmly]
    B -- No --> D[New branch from the<br/>production branch]
    D --> E[Ask for the smallest fix<br/>and a test]
    E --> F["/acp-review --diff"]
    F --> G[Pull request into production,<br/>approved by a person]
    G --> H[Release, and bring the fix<br/>into the working branch too]
    H --> I[Say: log this lesson]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class B ask
    class F cmd
```

`/acp-pr` opens pull requests into your working branch, so open this one yourself on GitHub. Forgetting to bring the fix into the working branch is the usual mistake: the next release then contains the bug again.

## 7. Letting the agent work alone

| About this workflow | |
|---|---|
| **When** | The plan is approved, the tasks are clear, and what remains is routine work |
| **Why** | Your time goes to the two moments that matter: approving the plan and judging the result |
| **Example** | Eight tasks add the same kind of form to eight pages. You check the first one, then let the agent finish the milestone and read eight small commits |
| **Skip it when** | The plan is new to you, there are no tests, or a task needs a payment, a password or an approval |

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Plan approved]) --> B["/acp-proceed<br/>do the first task"]
    B --> C{{"Good result?"}}
    C -- No --> D[Correct the plan or say<br/>'log this']
    D --> B
    C -- Yes --> E{{"Tests, a working branch,<br/>nothing needs approval?"}}
    E -- No --> B
    E -- Yes --> F["/acp-proceed --dry-run<br/>see what it would do"]
    F --> G["/acp-proceed --complete"]
    G --> H[Read the commits,<br/>one for each task]
    H --> I{{"All good?"}}
    I -- No --> J[Undo or correct<br/>that one commit]
    J --> H
    I -- Yes --> K([Ready for the release checks])
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class C,E,I ask
    class B,F,G cmd
```

| Command | What happens |
|---|---|
| `/acp-proceed` | One task, then it reports |
| `/acp-proceed --dry-run` | Shows which tasks it would do, changes nothing |
| `/acp-proceed --complete` | Asks once, then does every task left in the milestone, with a commit after each |
| `/acp-proceed --complete --yes` | The same, without asking first |

Work up to `--complete` in that order. It suits a milestone when you have reviewed every task, the project has tests, you are on a working branch, and nothing in the plan needs a payment, a password or an approval.

**Stay in control:** because every task has its own commit, you can undo one without losing the rest. Read the commits before you merge them.

## 8. Memory: teaching the agent

| About this workflow | |
|---|---|
| **When** | You correct the agent, make a choice that must stay, or find a solution worth repeating |
| **Why** | What you say in a chat is gone when the chat ends. What is written down is read again |
| **Example** | You say "dates are day first here" three weeks in a row. After "log this" it is a lesson, and later chats start with it |
| **Skip it when** | It only matters today |

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Something worth remembering]) --> B{{"What is it?"}}
    B -- "The agent did it wrong" --> C[Correct it and say 'log this']
    B -- "A choice that must stay" --> D["/acp-decide"]
    B -- "A solution to repeat" --> E["/acp-pattern-create"]
    B -- "A file to always read" --> F["/acp-index add"]
    B -- "Today's work" --> G["/acp-commit"]
    C --> H[Commit and push, so the<br/>whole team has it]
    D --> H
    E --> H
    F --> H
    G --> H
    H --> I["Once a month: /acp-memory-sync"]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class B ask
    class D,E,F,G,I cmd
```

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

## 9. Checking quality and safety

| About this workflow | |
|---|---|
| **When** | After each larger task, before every release, and before you use code from someone else |
| **Why** | Each check answers a different question. Good code can still be unsafe, and safe code can still differ from the plan |
| **Example** | You add a package you found online. `/acp-review` looks at how well it is written; `/acp-integrity` looks for hidden characters and suspicious downloads. You need both answers |

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([What do you want to know?]) --> B{{"About the code?"}}
    B -- "Is it well made?" --> C["/acp-review"]
    B -- "Can I trust it?" --> D["/acp-integrity"]
    B -- "How does it work?" --> E["/acp-audit"]
    A --> F{{"About plan and documents?"}}
    F -- "Do they agree?" --> G["/acp-validate"]
    F -- "Do they match the code?" --> H["/acp-sync"]
    C --> I{{"Critical or high findings?"}}
    D --> I
    I -- Yes --> J[Fix them and check again]
    I -- No --> K["/acp-ci<br/>the automatic checks"]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class B,F,I ask
    class C,D,E,G,H,K cmd
```

| Question | Command |
|---|---|
| Is this code well made and secure? | `/acp-review src/` |
| Can I trust this code? Hidden characters, suspicious downloads, altered files | `/acp-integrity src/` |
| Do the plan and documents agree with each other? | `/acp-validate` |
| Do the documents still match the code? | `/acp-sync` |
| How does this part work, and what are its weak points? | `/acp-audit <subject>` |
| Will the automatic checks pass? | `/acp-ci` |

- **Name your code folder** if it is not called `src/`, as in `/acp-review app/`. Without a name, the review takes `src/`, or else your whole project without ACP's own files.
- **The review has scripted rules for TypeScript, JavaScript, Bash and PowerShell.** For other languages it says `NOT reviewed` with the number of files: the scripts then look only for passwords and keys, and the rest is up to the agent.
- **For PowerShell on any computer** the rules need nothing extra. Microsoft's own checker adds more when you want it: `bash agent/scripts/acp.psscriptanalyzer.sh install`.
- `/acp-review --diff` looks only at files changed since the last commit. Use it often; do the full review before a release.
- **Part of each check is done by scripts, part by the agent.** The script part gives the same answer every time. Treat the agent's part as advice from a careful colleague.
- `/acp-ci` in your own project runs ACP's security and quality scans and skips the steps that only exist in the ACP repository. **Add your own tests** by copying `agent/configurables/ci.local.template.yml` to `ci.local.yml` in the same folder and filling in your commands. `/acp-pr` then runs them too.

### Making sure the software works

ACP standardises *how* you work. Whether the software *works* is a separate question that your project has to answer. A finished task, saved notes and clean scans do not show that a button does what it should.

**What your project needs besides ACP**

| You need | Why | Start with |
|---|---|---|
| Acceptance criteria | Nobody can check "it should work well" | One sentence for each task: "When I do X, I see Y" |
| Automated tests | People forget to check old features | The three things that would hurt most if they broke |
| Tests on every pull request | Tests that nobody runs protect nothing | A GitHub workflow that runs your test command |
| A person who tries it | Tests check what you thought of; people notice the rest | The main path, on a real device or browser |
| Approval by someone else | The maker overlooks their own mistakes | GitHub branch protection with one approval |
| A list of high-risk areas | Not every change needs the same care | Money, login, permissions, personal data |
| A way back, and a watchful eye | Some problems only appear with real users | A tested backup, error reports, the steps to undo a release |

**When is a change done?**

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([The agent says it is done]) --> B["/acp-review --diff"]
    B --> C{{"Is it a bug fix?"}}
    C -- Yes --> D[Show that the new test fails<br/>without the fix]
    C -- No --> E
    D --> E[Run your own tests]
    E --> F[Try it yourself]
    F --> G{{"Does it meet the<br/>acceptance criteria?"}}
    G -- No --> H["Back to /acp-proceed"]
    H --> B
    G -- Yes --> I["/acp-pr"]
    I --> J{{"High-risk area?"}}
    J -- Yes --> K[Approval by a person who<br/>knows that area]
    J -- No --> L[Approval by a colleague]
    K --> M([Merge])
    L --> M
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class C,G,J ask
    class B,H,I cmd
```

- **Ask for evidence, not for a promise.** "All tests pass" is a claim. The command, its result and the commit it was run on are evidence. The [definition of done](TEMPLATES.md#13-definition-of-done) has a place for them.
- **Evidence goes out of date.** If the code changes afterwards, run the checks again.
- **Let GitHub run the tests too.** An agent can misreport what happened on your computer. A required check on GitHub runs by itself.
- **For high-risk areas, use a second pair of eyes.** Another AI model can help to find mistakes, but it does not replace approval by a person.

**Example.** An agent adds a discount code to a shop. Its task is finished, the notes are saved and the scans are clean. A colleague tries it and uses the same code twice. No acceptance criterion said "once per customer", so nothing in the process could notice.

### What is really enforced?

| Rule | How strong it is |
|---|---|
| Plan first, one task at a time, log corrections, end with `/acp-commit` | **Guidance.** The agent is told to; it can miss it |
| Do not work on the production branch | **Guidance.** `/acp-pr` refuses to open a pull request from it, but nothing stops a commit |
| Scans and your own tests pass before a pull request | **Local block.** `/acp-pr` and `/acp-ci` stop with an error, but only when somebody runs them |
| Ask before a merge, release, force-push or deployment | **Local block, if you install it.** In Claude Code, a [guard](#guards-for-the-expensive-steps) asks you first. It recognises the usual commands, not every way to do it |
| No merge without a pull request, passing tests and an approval | **Merge block.** GitHub enforces it, but only after you turn it on for the branch |

To turn it on, run `bash agent/scripts/acp.branch-protection-setup.sh`. It shows settings based on your own branches and checks, and applies them only with `--yes`. Or by hand: on GitHub, open **Settings → Branches**, add a rule for the production and the working branch, and require a pull request, your own checks and one approval. Leave out checks that your project does not have, because a merge would wait for them forever.

### Guards for the expensive steps

*From v6.46.0.* Some steps are hard to undo: a merge, a release, a change to payments. Guards check them. They start as warnings, so you can try them without stopping anyone.

| Guard | What it answers |
|---|---|
| `bash agent/scripts/acp.guard.sh merge 12` | Did GitHub's checks pass on pull request 12, and is any review comment still open? |
| `bash agent/scripts/acp.guard.sh proof` | Does a change in a high-risk area have a test, and does the test of a bug fix fail on the old code? |
| `bash agent/scripts/acp.guard.sh tested` | Did `/acp-ci` pass on exactly this commit? |

Every guard gives one of three answers: **PASSED**, **BLOCKED** or **NOT CHECKED**. "Not checked" never counts as passed.

To set them up:

1. Copy `agent/configurables/guards.local.template.yml` to `guards.local.yml` in the same folder. List your high-risk areas and the command that tests them. Updates never touch your file.
2. In Claude Code, run `bash agent/scripts/acp.guard.sh install-hook`. It shows what it would add; `--apply` adds it. From then on the agent needs your yes before a merge, release, force-push or deployment.
3. After a week without false alarms, change `mode: warn` to `mode: block`.
4. To let GitHub run the proof too, copy `agent/templates/guards-workflow.yml.template` to `.github/workflows/acp-guards.yml` and make `acp-guards` a required check.

A guard is a safety net, not a lock. It cannot tell whether a test checks the right thing, and somebody who wants to avoid it can. A person still approves.

## 10. Scenario: releasing

| About this workflow | |
|---|---|
| **When** | A milestone is finished and users should get it |
| **Why** | Several small checks and one person's approval stand between a mistake and your users |
| **Example** | All tasks are done and the tests pass, but `/acp-sync` finds that the manual still shows the old menu. You correct it before the first question arrives |
| **Skip it when** | You publish nothing: then `/git-commit` is enough |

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

`/acp-pr` opens a pull request into your working branch after running the local checks. It needs the GitHub command line tool, `gh`. It uses the branch names from `git_workflow` in `agent/core/identity.yml`, and the default branch on GitHub if you left that out. It pushes only what the checks tested, so commit first. It never merges: that stays your decision.

The [release checklist](TEMPLATES.md#10-release-checklist) covers the rest.

## 11. Working with others

### Handing work to a person or another AI tool

| About this workflow | |
|---|---|
| **When** | Someone else continues, you change AI tool, or you will be away |
| **Why** | The other person cannot see your chat. A written handover holds the goal, what is done, what is left and what to watch out for |
| **Example** | You plan in Claude Code and a colleague builds in Cursor. `/acp-receive` shows them the open tasks and warns if they are on the wrong branch |
| **Skip it when** | The task is finished: the plan and commits already say enough |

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

**If two people add notes at the same time,** Git reports a conflict in `agent/memory/`. Run `bash agent/scripts/acp.records.sh resolve` to see whether both sides can be joined, and add `--apply` to do it. It keeps every entry of both sides, and leaves the file to you when the same finding was changed twice. A conflict in `agent/progress.yaml` is always yours to solve, because that is the plan.

### Two chats at once

**When:** two pieces of work do not touch the same files. **Why be careful:** two agents that change the same file overwrite each other's work without noticing.

Give each chat its own branch and its own task. If you often do this, install the optional `/acp-sessions` command (see [optional commands](#optional-commands)); it shows what each chat is working on.

### Reports for people outside the team

`/acp-stakeholder-report` writes one page in plain language: progress, risks and decisions needed. `/acp-report` is the detailed version for the team.

## 12. Updating and adjusting ACP

### Updating

| About this workflow | |
|---|---|
| **When** | `/acp-version-check-for-updates` finds a new version, or you need a fix from the [change log](../CHANGELOG.md) |
| **Why** | Updates bring corrections, including security ones. Committing first means you can always go back |
| **Example** | On Linux and Windows, v6.44.0 stops a harmful package from running a command during installation. Older versions stay open to it until you update |

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([New version available]) --> B[Commit your work]
    B --> C{{"Your version?"}}
    C -- "v6.40.0 or older" --> D[Run the installer once]
    C -- "v6.41.0 or newer" --> E["Preview: /acp-version-update --diff"]
    E --> F["/acp-version-update"]
    F --> G{{"From v6.43.6 or older?"}}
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

The second run is needed because the first one is still done by the old updater, which does not know the new files.

`/acp-version-check` shows your version. The installer is:

```bash
curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/agent/scripts/acp.install.sh | bash
```

**After the update, read "For you to decide".** From v6.46.0, the update and `/acp-init` list what only your project can know: missing or wrong branch names, a missing project name or description, and new versions waiting beside files you changed. ACP changes none of it.

Your plan, memory, project identity, coding standards and `Who You Are` text are never replaced. ACP's own commands and scripts are refreshed.

**If you changed one of ACP's own files,** the update keeps your version and saves the new one beside it as `<file>.acp-new`. Compare them, take over what you want and delete the `.acp-new` file. A few helper scripts must be replaced; your version is then saved in `agent/.acp-backup/`. It is still better not to edit files named `acp.*`: use `/acp-command-create` for your own command and `ci.local.yml` for your own checks.

**Coming from v6.44.0 or older with changed ACP files?** Commit your work, then run the installer above once in the project's main folder, instead of `/acp-version-update`. The old updater still overwrites them. The installer also repairs `AGENTS.md`: your own rules move into `Who You Are`, and a project description that an older update replaced comes back from your Git history. Read that section once afterwards.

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

## 13. Troubleshooting

| Problem | Cause | What to do |
|---|---|---|
| `/acp-` commands do not appear | The tool has not reloaded | Restart it or start a new chat |
| Copilot shows no commands | They are not created by default | Run the command below this table |
| "`progress.yaml` not found" | The project was set up before v6.44.0 | Run `/acp-version-update` twice, or copy the [template](TEMPLATES.md#2-progress-file) |
| The agent stops: "production branch" | You are on the branch that users get, and the agent was told not to work there. Only GitHub's own branch protection can really block it | `git switch develop` |
| The agent ignores the steps of a command | The chat is long and crowded | `/acp-commit`, then a new chat |
| It repeats an old mistake | The correction was not logged | Correct it again and say "log this" |
| The plan shows the wrong status | Work was done outside ACP | `/acp-update`, then `/acp-validate` |
| The chat ended before `/acp-commit` | The chat was full or closed | New chat: "Read the last commits and write the missing session entry", then `/acp-commit` |
| The dashboard leaves out a milestone | An entry is missing `priority` or has an unknown status | The dashboard names the entry; compare it with the [template](TEMPLATES.md#2-progress-file) |

**Create the commands for Cline** (from v6.46.0, not yet tested in Cline itself): run `bash agent/scripts/acp.install.sh --yes --cline`, then type `/acp-init.md` in Cline.

**Create the Copilot commands** in a project that already has ACP:

```bash
bash agent/scripts/acp.install.sh --yes --generate-prompts
```

### Windows line endings

The message `$'\r': command not found` means Git changed the line endings when the project was cloned. ACP v6.43.6 and later prevents it. Update ACP, commit, push, and then clone the project again.

### Still stuck?

`/acp-feedback` writes a clear problem report to `agent/feedback/`. Attach it to a [new issue](https://github.com/ssucipto/acp-enhanced/issues), after checking that it contains nothing private.

## 14. Command reference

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
