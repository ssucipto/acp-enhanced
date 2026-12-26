# ACP Enhanced: Quick Start

From an empty setup to your first finished task. Allow about 30 minutes.

ACP Enhanced gives your AI coding agent a written plan, a memory that survives between chats, and a set of commands such as `/acp-plan` and `/acp-proceed`. Everything is stored as ordinary text files in your project, in a folder called `agent/`.

When you are comfortable with this page, continue with the [User Guide](USER-GUIDE.md). Ready-made texts to copy are in [Templates](TEMPLATES.md).

## The whole journey

Blue boxes are commands you type; yellow boxes are your decisions.

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 28, "rankSpacing": 26, "wrappingWidth": 330, "padding": 8}} }%%
flowchart TD
    A([Your project]) --> B[1. Install ACP]
    B --> C[2. Describe your project]
    C --> D[3. Save the setup in Git]
    D --> E["4. Start the agent: /acp-init"]
    E --> F["5. Plan a small feature: /acp-plan"]
    F --> G{{"Is the plan right?"}}
    G -- No --> F
    G -- Yes --> H["6. Build it: /acp-proceed"]
    H --> I{{"Happy with the result?"}}
    I -- No --> J[Tell the agent what to change]
    J --> H
    I -- Yes --> K["7. Save the work: /git-commit"]
    K --> L["8. Save the memory: /acp-commit"]
    classDef cmd fill:#e3f2fd,stroke:#1565c0,color:#0d2b45
    classDef ask fill:#fff8e1,stroke:#b26a00,color:#3d2600
    class G,I ask
    class E,F,H,K,L cmd
```

## Before you start

| You need | Notes |
|---|---|
| A project folder that uses Git | A new, empty one is fine: run `git init` in it |
| An AI coding tool | Claude Code, Cursor, opencode or GitHub Copilot in VS Code |
| Bash, Git and curl | Already on most Macs and Linux computers |
| Python 3 | Used by the quality and security checks |
| On Windows | Git for Windows. Run the commands below in **Git Bash**, not PowerShell |

Save your current work in Git first, so you can always go back.

## Step 1: Install

Open a terminal **in your project folder** and run:

```bash
curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/scripts/acp-bootstrap.sh | bash
```

**Using GitHub Copilot?** Run this version instead, because Copilot's commands are not created by default:

```bash
curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/scripts/acp-bootstrap.sh | bash -s -- --generate-prompts
```

**Check it worked:** the last line says `Done. ACP Enhanced is ready.`

**Using Cline?** After the installation, run `bash agent/scripts/acp.install.sh --yes --cline`. In Cline, type `/acp-init.md`. We have not tested this in Cline itself yet.

**Using another tool?** If it can read your project's files, type the request in full instead: *Read and follow `agent/commands/acp.init.md`.* The same works for every other command.

## Step 2: Describe your project

The agent reads these files at the start of its work. Fill them in once.

1. **`agent/core/identity.yml`**: replace every `YOUR_...` value with your project's name, type and tools. See the [filled-in example](TEMPLATES.md#1-project-identity).
2. **`AGENTS.md`**: find `## Who You Are` and replace the `TODO` line with two or three sentences about your project.

Setup has also created `agent/progress.yaml`, where all plans and progress are kept. You do not need to edit it; the commands do that.

## Step 3: Save the setup in Git

```bash
git add -A
git commit -m "chore: add ACP Enhanced"
git switch -c develop
```

The last line creates a working branch, so your main branch stays clean. If you already use a different working branch, switch to that one instead.

## Step 4: Start the agent

Open your AI tool in the project folder, start a new chat and type:

```text
/acp-init
```

The agent reads your setup and code, then tells you what it understood and what to do next. Correct anything it got wrong.

> **The command does not appear?** Restart the tool, or start a new chat. You can always type this instead: *Read and follow `agent/commands/acp.init.md`.*

## Step 5: Plan something small

Choose a feature that would take you a few hours. Describe the result you want, not the code:

```text
/acp-plan new feature: users can reset their password by email
```

The agent asks questions, then writes a milestone (the goal) and tasks (the steps). **Read the tasks before you continue.** Changing a plan takes a minute; changing finished code takes much longer.

## Step 6: Build it

```text
/acp-proceed
```

The agent does **one** task, checks it and reports back. Look at the result and try it yourself. If something is wrong, say so in plain words:

```text
The reset link should expire after 30 minutes, not 24 hours. Please fix it and log this correction.
```

## Step 7: Save the work

```text
/git-commit
```

The agent writes the change log entry and the commit. Repeat steps 6 and 7 until the plan is done.

## Step 8: Save the memory

Before you close the chat, always run:

```text
/acp-commit
```

This records what was done, what was left and what was learned. Without it, the next chat starts without that knowledge.

## Next time

| You want to | Type |
|---|---|
| Continue with the next task straight away | `/acp-resume` |
| Look around first, then decide | `/acp-init`, then `/acp-status` |
| See the list of commands | `/acp-help` |

## If something goes wrong

| Problem | What to do |
|---|---|
| The install stopped halfway, or a command is missing | Run the same install command again. It restores missing files and keeps your plan, memory and settings |
| `/acp-` commands do not appear | Restart the tool. For Copilot, check that `.github/prompts/` exists; if not, use the Copilot version of step 1 in the User Guide's [troubleshooting](USER-GUIDE.md#13-troubleshooting) |
| The agent says you are on the production branch | Run `git switch develop` |
| `$'\r': command not found` on Windows | See [Windows line endings](USER-GUIDE.md#windows-line-endings) |

That is the whole loop: **plan, build, check, save**. It keeps the work organised, but it does not prove that your software works. Before real users get it, read [Making sure the software works](USER-GUIDE.md#making-sure-the-software-works).

The [User Guide](USER-GUIDE.md) shows how to use it for larger work.
