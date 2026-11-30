# Agentic AI bootcamp: build a bike store website with GitHub Copilot

> **In the Agentic Data Bootcamp** this is Lab 06. The bootcamp's Lab 00 has already deployed your own
> Cosmos DB and Foundry accounts; your lab dashboard shows their values. They bill only what you use, so
> this lab is available whenever you want to work on it.

Build **Summit & Spoke**, an outdoor and bike store website with an AI gear expert, in Visual Studio Code with GitHub Copilot. You don't write the code yourself: you steer Copilot with two files.

![Example bike store website with winter vibe](resources/bikeshop_website_example_winter.png)

| File | Purpose |
|---|---|
| [`resources/copilot-instructions.md`](resources/copilot-instructions.md) | The **constitution**: guardrails Copilot follows in every chat (plain HTML/CSS/JS, no backend, protect credentials, one step at a time). |
| [`resources/prompt.txt`](resources/prompt.txt) | The **prompts**: numbered steps you paste into Copilot chat one at a time. |

## What you build

1. **Connect:** sign in with your lab account and reach your Cosmos DB account and Foundry model endpoint.
2. **Chat:** a mock chat, then a live chat with history stored in Cosmos DB.
3. **Product store:** vectorize `products.sample.json` into Cosmos DB and ask catalog questions with RAG.
4. **Polish:** make it look like a real outdoor and bike store, with a winter vibe.

## Prerequisites

- Visual Studio Code with GitHub Copilot (agent mode) and the Live Server extension (`ritwickdey.LiveServer`).
- The lab account on your lab dashboard. In step 02 you sign in to the Azure CLI with it yourself (`az login`); never paste its password into the chat.
- The Azure CLI, which Copilot uses to get your Entra tokens.
- The values from your lab dashboard (none are secrets), which you fill in at step 00d:

| Dashboard value | Used for |
|---|---|
| `CosmosEndpoint`, `CosmosDatabase` | `COSMOS_ENDPOINT` and `COSMOS_DATABASE`: chat history and products (containers `chats`, `products`, `test`) |
| `FoundryEndpoint` | `FOUNDRY_ENDPOINT`: model base URL, without a trailing slash or `/openai` suffix |
| `ChatDeploymentName` | `CHAT_DEPLOYMENT`: the chat model deployment, `gpt-5.4-mini` |

Models are `gpt-5.4-mini` and `text-embedding-3-small` (1536 dimensions). Access is Entra only, with no keys; RBAC can take a few minutes to propagate.

The original lab used `gpt-4.1-mini`, which Microsoft now lists as Deprecated (no longer available to new customers). The bootcamp deploys `gpt-5.4-mini` instead, and the constitution calls it through the version-free v1 API.

## Challenges and solutions

| Challenge | Solution (spoiler warning) |
|---|---|
| [1 - Connect to Cosmos DB and Foundry](challenges/challenge-01.md) **<- Start here** | [Solution 1](walkthrough/solution-01.md) |
| [2 - Build the chat app](challenges/challenge-02.md) | [Solution 2](walkthrough/solution-02.md) |
| [3 - Build the product store with RAG](challenges/challenge-03.md) | [Solution 3](walkthrough/solution-03.md) |
| [4 - Make it look like a real store](challenges/challenge-04.md) | [Solution 4](walkthrough/solution-04.md) |

## How to run

1. Open this folder in VS Code and open Copilot chat (or start from a new `bootcamp-cosmosdb` folder as in prompts 00a-00b).
2. Paste the prompts one by one and check each result before the next.
3. Open `chatapp/index.html` with Live Server (right-click, **Open with Live Server**).

## Good to know

- Everything runs locally in the browser; nothing is deployed to Azure.
- Access tokens are short-lived and kept in a git-ignored file (`chatapp/config.local.js`). Never commit credentials.
- Direct browser access to Azure services is fine for this bootcamp, but it is not a production architecture.

Adapted from [agentic-ai-bootcamp-cosmosdb](https://github.com/Natethebuilder/agentic-ai-bootcamp-cosmosdb), written by René Bremer.
