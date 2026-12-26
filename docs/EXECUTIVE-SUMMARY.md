# ACP Enhanced: Executive Summary

For anyone deciding whether a team should use ACP Enhanced. It takes about five minutes to read. No technical knowledge is needed.

## In brief

AI coding agents are fast, but they forget everything when a chat ends, and they often start building before the goal is clear. ACP Enhanced gives them **a written plan, a lasting memory and a fixed way of working**, stored as ordinary text files inside the project.

- **What it is:** a set of instructions, commands and checking scripts that work with Claude Code, Cursor, opencode and GitHub Copilot. It is free, under the MIT licence.
- **What it changes:** people decide *what* is built and approve it. The agent does the work in small steps that can be checked and undone.
- **What it is not:** another AI, or proof that the software works. Your own tests, a person trying the result and an approval are still needed.

**Recommendation:** use it for software that will be maintained for months, or that more than one person or AI tool works on. Try it on one real project for two weeks before deciding for the whole team.

## Why a way of working is needed

| Without one | What it costs | What ACP does |
|---|---|---|
| Every chat starts from zero | You explain the same things again and again | Notes from earlier sessions are read at the start |
| The agent builds before the goal is clear | Finished work has to be redone | A plan you can read and change comes first |
| The same mistake returns | Time, and trust in the tool | Corrections are written down and read again later |
| Settled choices are reopened | Parts of the software contradict each other | Decisions are recorded with their reasons |
| Nobody can say why something was built | Slow handovers and difficult audits | Plan, tasks and decisions stay in the project's history |
| Problems are found after release | Repairs are most expensive then | Quality and security checks run before release |
| Knowledge sits in one person's chats | Work stops when that person is away | Handovers are written, and shared with the team |

## How it works

Blue boxes are commands; yellow boxes are decisions made by a person.

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([A goal in plain words]) --> B["Plan: /acp-plan<br/>the goal, split into small tasks"]
    B --> C{{"A person approves the plan?"}}
    C -- "Not yet" --> B
    C -- Yes --> D["Build: /acp-proceed<br/>one task at a time"]
    D --> E["Check: /acp-review<br/>quality and security"]
    E --> F{{"A person accepts the result?"}}
    F -- "Not yet" --> D
    F -- Yes --> G["Save: /acp-commit<br/>what was done and learned"]
    G --> H([Next goal, with everything learned so far])
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class C,F ask
    class B,D,E,G cmd
```

The two yellow boxes are the point of the method. A wrong plan is corrected in minutes, before any code exists. A wrong result is found while it is still small.

## What each person gains

| Role | Gain |
|---|---|
| Owner or manager | Progress in plain language, and a record of what was decided and why |
| Developer | Less repeating, smaller steps, and a safe way to go back |
| Reviewer | A stated goal to compare the work with, and routine checks already done |
| New team member | Plan, decisions and lessons in one place |
| Security or compliance | A record of tasks and decisions, and repeatable scans |

## The workflows, and when to use them

| Situation | Workflow | Why it is worth it |
|---|---|---|
| A normal day | Start, do one task, check, save | The next day starts where this one ended |
| The project already has code | Let the agent study it before it changes anything | It follows the choices already made |
| A new feature | Clarify, plan, approve, build | Misunderstandings appear before the work is done |
| A bug | Find the cause, prove the fix with a test | The bug does not quietly come back |
| Much routine work | Let the agent finish an approved milestone alone | Your time goes to the plan and the result |
| A release | Check, open a pull request, a person approves | No single mistake goes straight to users |
| Someone else takes over | Written handover | Nothing depends on one person's memory |

The [User Guide](USER-GUIDE.md) explains each one, with an example and a flowchart.

## Is it right for you?

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([A software project]) --> B{{"Do you use an AI coding agent?"}}
    B -- No --> N[ACP adds little]
    B -- Yes --> C{{"Will it be maintained<br/>for months?"}}
    C -- Yes --> Y["Use ACP: start with<br/>a two-week trial"]
    C -- No --> D{{"Do several people or<br/>AI tools work on it?"}}
    D -- Yes --> Y
    D -- No --> S[Skip it: a quick experiment<br/>does not need a plan]
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class B,C,D ask
```

## What ACP does not do: prove that the software works

ACP answers two questions: *are we following the plan, and will we remember it?* It does not answer a third: *does the software do what users need?* An agent can finish its task, save its notes, pass the scans, and still deliver a button that does nothing.

| ACP Enhanced gives you | You still have to provide |
|---|---|
| One way to plan, build, check and hand over | Clear requirements, and someone who decides what is right |
| Shared memory of decisions and lessons | Your own coding standards, written down |
| Scans for known quality and security problems | Automated tests of what your software must do |
| Tasks and commits that can be traced | Tests that run by themselves for every pull request |
| A reminder that a person should approve | A person who tries the result and approves it |
| A release checklist | A way to go back, and someone watching after a release |

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([A change is finished]) --> B{{"Did we follow the plan?<br/>ACP helps here"}}
    B -- Yes --> C{{"Do your own tests pass?<br/>Your team provides them"}}
    C -- Yes --> D{{"Did a person try it?<br/>Your team does this"}}
    D -- Yes --> E{{"Did someone else approve?<br/>GitHub can require this"}}
    E -- Yes --> F([Ready for users])
    B -- No --> G[Back to the task]
    C -- No --> G
    D -- No --> G
    E -- No --> G
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class B,C,D,E ask
```

All four answers must be yes. The User Guide describes [what your team needs](USER-GUIDE.md#making-sure-the-software-works).

## What it costs, and its limits

- **Time to start:** about 30 minutes for the [Quick Start](QUICK-START.md), and a few days to form the habit.
- **A little time each day:** reading plans and ending chats properly. For very small changes the full method is too much, and the guide says when to skip it.
- **AI usage:** the agent reads the plan and notes at the start of a chat, which uses some of its capacity.
- **It guides; it does not enforce.** The agent is told the rules, but it can still miss or skip a step. For rules that must never be broken, such as "no release without approval", also turn on branch protection in GitHub.
- **The benefit is not measured yet.** Shared plans and notes make the way of working consistent. We have no figures that show how much better the finished software becomes, which is why we recommend a trial.
- **Checks are not proof.** The scripted checks find known problems. The agent's own judgement can differ from one run to the next.
- **Notes are shared.** Plans and memory become part of the project, so passwords and customer data must never go in them.

## How to try it

1. **Choose** one real project and one feature of a few days.
2. **Set it up** with the [Quick Start](QUICK-START.md), and protect the production branch in GitHub.
3. **Work with it for two weeks,** using the workflows above.
4. **Compare** with how you worked before:

| Question | How to tell |
|---|---|
| Is less work redone? | Count the tasks that had to be built again |
| Do chats start faster? | Note how often you explain the same thing twice |
| Are problems found earlier? | Compare findings before release with those after it |
| Can someone else take over? | Let a colleague continue from a written handover |

5. **Decide:** keep it, adjust it or stop. Everything is ordinary text in your project, so the plans and decisions remain readable if you stop.
