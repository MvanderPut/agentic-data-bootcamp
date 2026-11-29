# Challenge 01: Connect to Cosmos DB and Foundry

**[Home](../Readme.md)** - [Next Challenge](challenge-02.md)

## Goal

Set up VS Code with GitHub Copilot, agree on the guardrails in the constitution and verify that you can reach your own Cosmos DB account and Foundry model endpoint with your Entra identity.

## Actions

* Create a new folder `bootcamp-cosmosdb`, open it in VS Code and open Copilot chat (prompts 00a-00b).
* Copy this lab's `.github/copilot-instructions.md` (in `labs/06-cosmosdb-agentic-ai` of the extracted Student ZIP) into the folder `.github`.
* Install the Live Server extension (`ritwickdey.LiveServer`).
* Fill in the values from your lab dashboard (prompt 00d), including `ChatDeploymentName`.
* Paste prompts 01-04 from [prompt.txt](../resources/prompt.txt) one by one: read the constitution, sign in with your lab account, list the Cosmos DB containers and ask your chat deployment (`gpt-5.4-mini`) for the capital of France.

## Success criteria

* You discussed the constitution with Copilot and understand why the app is browser-only.
* Copilot lists the containers `chats`, `products` and `test` in your database.
* Copilot gets an answer from `gpt-5.4-mini` through your Foundry endpoint.
* No token or credential was shown in the chat or saved in a committed file.

## Learning resources

* [Azure Cosmos DB role-based access control](https://learn.microsoft.com/en-us/azure/cosmos-db/role-based-access-control)
* [Azure OpenAI in Foundry Models with Microsoft Entra ID](https://learn.microsoft.com/en-us/azure/ai-services/openai/how-to/managed-identity)
