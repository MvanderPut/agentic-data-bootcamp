# Agentic AI bootcamp: build a bike store website with GitHub Copilot

> **In the Agentic Data Bootcamp** this is Lab 06. The bootcamp's Lab 00 has already deployed your own
> Cosmos DB and Foundry accounts; your lab dashboard shows their values. They bill only what you use, so
> this lab is available whenever you want to work on it.

Build **Summit & Spoke**, an outdoor and bike store website with an AI gear expert, in Visual Studio Code with GitHub Copilot. You don't write the code yourself: you steer Copilot with two things, the **constitution** and the **prompts** in the challenges.

![Example bike store website with winter vibe](images/bikeshop_website_example_winter.png)

| Item | Purpose |
|---|---|
| [`.github/copilot-instructions.md`](.github/copilot-instructions.md) | The **constitution**: guardrails Copilot follows in every chat (plain HTML/CSS/JS, no backend, protect credentials, one step at a time). |
| [`challenges/`](challenges/challenge-01.md) | The **prompts**: numbered steps you paste into Copilot chat one at a time. |
| [`bootcamp_chatapp/`](bootcamp_chatapp) | Your working folder: it starts with `connection.txt`, `helloworld.html` and `products.sample.json`, and Copilot builds the app in it. |

## What you build

1. **Connect:** sign in with your lab account and reach your Cosmos DB account and Foundry model endpoint.
2. **Chat:** a mock chat, then a live chat with history stored in Cosmos DB.
3. **Product store:** vectorize `products.sample.json` into Cosmos DB and ask catalog questions with RAG.
4. **Polish:** make it look like a real outdoor and bike store, with a winter vibe.

## Prerequisites

- A GitHub Codespace of the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp) opened in Visual Studio Code desktop (recommended; GitHub Copilot, Live Server and the Azure CLI are preinstalled), or Visual Studio Code on your own machine with GitHub Copilot (agent mode), the Live Server extension (`ritwickdey.LiveServer`) and the Azure CLI.
- The lab account on your lab dashboard. In prompt 02 you sign in to the Azure CLI with it yourself (`az login --use-device-code`); never paste its password into the chat.
- The values from your lab dashboard (none are secrets), which you fill in `bootcamp_chatapp/connection.txt`:

| Dashboard value | Used for |
|---|---|
| `CosmosEndpoint`, `CosmosDatabase` | `COSMOS_ENDPOINT` and `COSMOS_DATABASE`: chat history and products (containers `chats`, `products`, `test`) |
| `FoundryEndpoint` | `FOUNDRY_ENDPOINT`: model base URL, without a trailing slash or `/openai` suffix |
| `ChatDeploymentName` | `CHAT_DEPLOYMENT`: the chat model deployment, `gpt-5.4-mini` |
| `EmbeddingDeploymentName` | `EMBEDDING_DEPLOYMENT`: the embeddings model deployment, `text-embedding-3-small` |

Models are `gpt-5.4-mini` (`CHAT_DEPLOYMENT`) and `text-embedding-3-small` (`EMBEDDING_DEPLOYMENT`, 1536 dimensions). Access is Entra only, with no keys; RBAC can take a few minutes to propagate.

The original lab used `gpt-4.1-mini`, which Microsoft now lists as Deprecated (no longer available to new customers). The bootcamp deploys `gpt-5.4-mini` instead, and the constitution calls it through the version-free v1 API.

## Challenges

| Challenge |
|---|
| [1 - Connect to Cosmos DB and Foundry](challenges/challenge-01.md) **<- Start here** |
| [2 - Build the chat app](challenges/challenge-02.md) |
| [3 - Build the product store with RAG](challenges/challenge-03.md) |
| [4 - Make it look like a real store](challenges/challenge-04.md) |

## How to run

1. Open this lab folder in VS Code (**File** > **Open Folder…**; in a Codespace enter `/workspaces/agentic-data-bootcamp/labs/06-cosmosdb-agentic-ai/`) and open Copilot chat. Copilot reads the constitution in `.github` only when this folder is open.
2. Paste the prompts one by one and check each result before the next.
3. Open `bootcamp_chatapp/index.html` with Live Server (right-click, **Open with Live Server**). Live Server is not started by installing it, and the app should run through it rather than `file://`, because browsers block calls from `file://` pages to the Azure endpoints (CORS).

## Good to know

- Everything runs in the browser, locally or in a GitHub Codespace; nothing is deployed to Azure.
- Your Cosmos DB account accepts browser calls only from `http://localhost:5500` and `http://127.0.0.1:5500`. In a Codespace, open it in **VS Code desktop** (Command Palette: **Codespaces: Open in VS Code Desktop**): VS Code then forwards Live Server's port 5500 to `localhost:5500` on your machine. Check that the **Ports** tab shows `localhost:5500` as the forwarded address of port 5500; if it shows another port, close whatever uses port 5500 on your machine (for example a local Live Server) and set it back with **Change Local Address Port** on that row. VS Code in the browser uses a `https://<codespace>-5500.app.github.dev` address instead, which Cosmos DB blocks.
- Sign in with `az login --use-device-code`, because the browser sign-in cannot redirect back to a Codespace. Open https://microsoft.com/devicelogin in a private browser window and use your lab account, not your work account.
- Access tokens are short-lived and kept in a git-ignored file (`bootcamp_chatapp/config.local.js`). Never commit credentials.
- Direct browser access to Azure services is fine for this bootcamp, but it is not a production architecture.

Adapted from [agentic-ai-bootcamp-cosmosdb](https://github.com/rebremer/agentic-ai-bootcamp-cosmosdb), written by René Bremer.
