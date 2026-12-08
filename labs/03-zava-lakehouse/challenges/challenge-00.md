# Challenge 00: Get ready

**[Home](../Readme.md)** - [Next Challenge](challenge-01.md)

> ⏱️ Before the session · **Story so far:** Before the session: get your Codespace or laptop and Copilot ready. Nothing is built yet.

## Goal

Get the tools, sign in, and let Copilot confirm that you can reach your Fabric workspace and that it holds none of this lab's items yet. Nothing is created in Fabric yet.

> In the bootcamp you don't create a workspace or capacity. Lab 00 already gave you your own **Fabric workspace** (see your lab dashboard) on your own F2 capacity, where you are a **Contributor**. Labs 02 and 04 use the same workspace, so it may already hold their items: leave them alone. You can set up before the session, but your capacity stays paused until your organizers activate it for the session.

## Set up

Choose one option. Both end with Copilot running in this lab's folder, with the Azure CLI signed in to your lab account. Never paste passwords, temporary access passes or tokens into the chat.

### Option A (recommended): a GitHub Codespace

A Codespace has every bootcamp tool preinstalled (Azure CLI, GitHub Copilot CLI, Python, Fabric CLI), so you install nothing on your own machine.

1. On the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp), select **Code** → **Codespaces** → **Create codespace on main** and wait for setup to finish.
2. Select **File** → **Open Folder…**, enter `/workspaces/agentic-data-bootcamp/labs/03-zava-lakehouse/` and select **OK**. Copilot reads this lab's instructions only when you work from this folder.
3. Open a terminal (**Terminal** → **New Terminal**) and sign in to Azure with the lab account from your dashboard:

   ```bash
   az login --use-device-code
   ```

   Open https://microsoft.com/devicelogin in a private browser window, enter the code shown in the terminal and sign in with your lab account. A Codespace can't receive a browser sign-in, so always use `--use-device-code` there.
4. **Add the Fabric skills.** These teach Copilot how to work with Fabric. Skip this step if `copilot plugin list` already shows `fabric-skills`.

   ```bash
   copilot plugin marketplace add microsoft/skills-for-fabric
   copilot plugin install fabric-skills@fabric-collection
   copilot plugin list
   ```

   Afterwards, `copilot plugin list` should show `fabric-skills`. Inside a running Copilot session, the same commands start with `/plugin` instead of `copilot plugin`.
5. Start Copilot CLI with `copilot`. If it asks you to sign in, enter `/login` and follow the device-code prompt with the GitHub account that holds your Copilot seat. If it asks whether you trust the files in this folder, choose yes.

### Option B: your own machine

Run these steps in a terminal (PowerShell on Windows, Terminal on macOS).

1. **Install the tools.** Git, Python, the Azure CLI and GitHub Copilot CLI. Skip this if you installed them in Lab 01. Windows (PowerShell):

   ```powershell
   winget install --id Git.Git -e
   winget install --id Python.Python.3.12 -e
   winget install --id Microsoft.AzureCLI -e
   winget install GitHub.Copilot
   ```

   macOS:

   ```bash
   brew install git python azure-cli
   brew install --cask copilot-cli
   ```

   Close and reopen the terminal, then check that each tool answers. Python must be 3.10 or newer (use `python3` on macOS).

   ```text
   git --version
   python --version
   az version
   copilot version
   ```

2. **Get the lab files.** Download and extract the Student ZIP, or clone the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp), and go into this lab's folder, `labs/03-zava-lakehouse`. Stay in this folder for the whole lab.

   ```text
   git clone https://github.com/Natethebuilder/agentic-data-bootcamp.git
   cd agentic-data-bootcamp/labs/03-zava-lakehouse
   ```

   With the Student ZIP, go into the `labs/03-zava-lakehouse` folder of the extracted ZIP instead.

3. **Sign in to Azure** with the lab account from your dashboard. `--use-device-code` works everywhere: open https://microsoft.com/devicelogin, enter the code shown in the terminal and sign in with your lab account. If it reports no subscription, use `az login --use-device-code --allow-no-subscriptions`.

   ```text
   az login --use-device-code
   ```

4. **Add the Fabric skills and start Copilot** as in steps 4 and 5 of Option A. For Copilot, use the GitHub account that holds your Copilot seat, not your lab account.

## Prompts

Paste the prompts one at a time. After each plan, reply `approve`, `change: <what>` or `stop`.

### Meet Copilot (01)

```text
01. Hi! In a few short bullets, explain how you'll help me in this lab and what you will never do without my OK.
```

Copilot summarizes the lab rules: it shows a plan, waits for your reply and never runs anything without your OK.

### Check your access (02)

```text
02. My Fabric workspace is "<your workspace name>". Check that I'm signed in as the right user, that this workspace holds none of this lab's items yet (ignore any other items) and that it's on an active capacity. Only look, don't change anything.
```

Replace `<your workspace name>` with the **Fabric workspace** value from your lab dashboard. Copilot only looks; it reports your account, the workspace and its capacity. Items from Labs 02 and 04 may already be there; Copilot leaves them alone. If the capacity is paused, your organizers haven't activated it for the session yet: run this prompt again once they have.

## Success criteria

- `git --version`, `python --version`, `az version` and `copilot version` all answer.
- `copilot plugin list` shows `fabric-skills`.
- Copilot explains the lab rules in a few bullets.
- Copilot confirms your lab account, a workspace with none of this lab's items yet and an active capacity.
- Nothing was created in Fabric.

## Learning resources

- [GitHub Codespaces](https://docs.github.com/en/codespaces/overview)
- [GitHub Copilot CLI](https://docs.github.com/en/copilot/concepts/copilot-surfaces/copilot-cli)
- [Sign in with the Azure CLI](https://learn.microsoft.com/en-us/cli/azure/authenticate-azure-cli)
- [Skills for Fabric](https://github.com/microsoft/skills-for-fabric)

Stuck? See [If something goes wrong](../Readme.md#if-something-goes-wrong).
