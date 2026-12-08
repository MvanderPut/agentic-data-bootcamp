# Challenge 06: Lab 06 - Cosmos DB agentic AI

**[Home](../Readme.md)** - [Previous Challenge](challenge-05.md)

## Goal

Build **Summit & Spoke**, an outdoor and bike store website with an AI gear expert, in VS Code with
GitHub Copilot. You steer Copilot with a constitution and numbered prompts; the app keeps its chat
history and vectorized product catalog in your own Cosmos DB account and calls your own Foundry
models.

## When it runs

Any time. Your Cosmos DB and Foundry accounts are pay-per-use and need no activation.

## Actions

Open a GitHub Codespace (recommended: every tool is preinstalled): on the
[bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp) select **Code** →
**Codespaces** → **Create codespace on main** and open the folder
`/workspaces/agentic-data-bootcamp/labs/06-cosmosdb-agentic-ai/` (**File** → **Open Folder…**). You need
no terminal: in prompt 02, Copilot starts the Azure sign-in with a device code from the chat, and you sign in
with your lab account and Temporary Access Pass.
On your own machine, download and extract the Student ZIP instead and open the same lab folder in VS Code.
Then open the [lab overview](../labs/06-cosmosdb-agentic-ai/Readme.md)
([online](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labs/06-cosmosdb-agentic-ai/Readme.md))
and work through its challenges:

1. [Connect to Cosmos DB and Foundry](../labs/06-cosmosdb-agentic-ai/challenges/challenge-01.md)
2. [Build the chat app](../labs/06-cosmosdb-agentic-ai/challenges/challenge-02.md)
3. [Build the product store with RAG](../labs/06-cosmosdb-agentic-ai/challenges/challenge-03.md)
4. [Make it look like a real store](../labs/06-cosmosdb-agentic-ai/challenges/challenge-04.md)

## Success criteria

* The chat answers from your chat deployment and keeps its history in the `chats` container.
* Catalog questions are answered from the vectorized `products` container.
* No token or credential is shown in the chat or saved in a committed file.
