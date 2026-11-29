# Lab 01: Foundations

Prepare your own machine for the rest of the bootcamp: PowerShell 7, Node.js, GitHub Copilot CLI,
and then, with Copilot's help, the Azure CLI, GitHub CLI, Fabric and Rayfin tooling, AI skills and
MCP servers that the later labs use. This lab needs no Azure resources and runs at any time.

**Accounts:** sign in to GitHub Copilot with the GitHub account that holds the Copilot seat your
organizers arranged (AI credits are provided). Sign in to the Azure CLI and the Fabric CLI with the
**lab account** on your lab dashboard, not your company account. The lab account can read its own
resource group, so `az login` finds the event subscription.

## 🚀 Quick setup

The installer is for **Windows**. Open **Windows PowerShell** and paste the following command:

```powershell
mkdir C:\WinterBootcamp -Force; cd C:\WinterBootcamp; irm "https://raw.githubusercontent.com/Natethebuilder/agentic-data-bootcamp/main/labs/01-foundations/installCopilot.ps1" -OutFile ".\installCopilot.ps1"; powershell.exe -ExecutionPolicy Bypass -File ".\installCopilot.ps1"
```

The installer ([installCopilot.ps1](installCopilot.ps1)) will:

- Check/install PowerShell 7
- Install/update Node.js 24 LTS
- Install/update GitHub Copilot CLI
- Open GitHub Copilot CLI
- Use `C:\WinterBootcamp` as the working directory

On macOS or Linux, install [PowerShell 7](https://learn.microsoft.com/powershell/scripting/install/installing-powershell),
[Node.js 24 LTS](https://nodejs.org) and GitHub Copilot CLI (`npm install -g @github/copilot`) yourself,
then start `copilot` in an empty working folder.

## Open copilot
Login to copilot:
```copilot
/login
```

Install all is needed for the Winter Bootcamps:
```copilot
execute https://raw.githubusercontent.com/Natethebuilder/agentic-data-bootcamp/main/labs/01-foundations/copilot-prompt.md
```

Copilot works through [copilot-prompt.md](copilot-prompt.md): it checks and installs the tools,
signs them in, installs the Azure, Fabric, Rayfin and Foundry skills, configures the Microsoft Learn,
GitHub and Azure MCP servers, and ends with a status report. Choose the lab account whenever a
sign-in asks for an Azure or Fabric identity.

Adapted from [WinterBootcampFoundations](https://github.com/Natethebuilder/WinterBootcampFoundations),
written by Remco van Dam.
