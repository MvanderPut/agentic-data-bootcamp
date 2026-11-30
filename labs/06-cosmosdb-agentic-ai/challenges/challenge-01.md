# Challenge 01: Connect to Cosmos DB and Foundry

**[Home](../Readme.md)** - [Next Challenge](challenge-02.md)

> All materials, including the prompts ([`prompt.txt`](../resources/prompt.txt)) and the constitution ([`copilot-instructions.md`](../resources/copilot-instructions.md)), are in `labs/06-cosmosdb-agentic-ai` of the Student ZIP and on GitHub at [Natethebuilder/agentic-data-bootcamp](https://github.com/Natethebuilder/agentic-data-bootcamp/tree/main/labs/06-cosmosdb-agentic-ai).

## Goal

Set up VS Code with GitHub Copilot, agree on the guardrails in the constitution and verify that you can reach your own Cosmos DB account and Foundry model endpoint with your Entra identity.

## Prompts

Complete 00a yourself, then paste the remaining prompts from [prompt.txt](../resources/prompt.txt) into Copilot one at a time. Replace dashboard placeholders before sending.

### Prepare VS Code (00a-00d)

```text
00a. Create new folder bootcamp-cosmosdb, open folder in Visual Studio Code and open GHCP chat
```

```text
00b. Create new folder .github and download the constitution from https://raw.githubusercontent.com/Natethebuilder/agentic-data-bootcamp/main/labs/06-cosmosdb-agentic-ai/resources/copilot-instructions.md. Save it as .github/copilot-instructions.md in the workspace.
```

The same file is in `labs/06-cosmosdb-agentic-ai/resources` of the Student ZIP if you prefer to copy it yourself.

```text
00c. Install the extension "Live Server" (Ritwick Dey, ritwickdey.LiveServer) via the Extensions view, or run code --install-extension ritwickdey.LiveServer.
```

```text
00d. Fill in the values from your lab dashboard. They are used in all remaining steps:
COSMOS_ACCOUNT_NAME = "<<CosmosAccountName, e.g. cosmosdb-akxrmfe6rcnty-0010>>"
COSMOS_DATABASE = "<<CosmosDatabase, e.g. cosmosbc>>"
FOUNDRY_ENDPOINT = "<<FoundryEndpoint, e.g. https://foundry-akxrmfe6rcnty-0010.services.ai.azure.com>>"
CHAT_DEPLOYMENT = "<<ChatDeploymentName, e.g. gpt-5.4-mini>>"
```

### Agree and sign in (01-02)

```text
01. Read the constitution in folder .github. Discuss its main choices and trade-offs with me. Don't deploy anything yet.
```

Accept the [constitution](../resources/copilot-instructions.md) before building anything. Use only the lab account from your dashboard: sign in to the Azure CLI with it yourself (`az login`) when Copilot asks, and never paste its password into the chat.

```text
02. Ask me to sign in to the Azure CLI myself with my lab account (az login). Never ask for, show or store my password. In the remaining of the hackathon, this account will be used to authenticate to Azure and the Foundry and Cosmos DB endpoints. Don't output other users in the chat.
```

### Check connectivity (03-04)

```text
03. Check for connectivity to Cosmos DB account "<COSMOS_ACCOUNT_NAME from 00d>" (endpoint https://<COSMOS_ACCOUNT_NAME from 00d>.documents.azure.com:443/) and db name "<COSMOS_DATABASE from 00d>". List all containers in database.
```

```text
04. Check for connectivity to Foundry endpoint <FOUNDRY_ENDPOINT from 00d> by asking what is the capital of France using model deployment "<CHAT_DEPLOYMENT from 00d>". Use the Entra token with audience https://cognitiveservices.azure.com
```

On 401/403, retry at most once, then stop and ask. Do not switch identities.

## Success criteria

* The constitution is installed and accepted, and Live Server is installed.
* Copilot lists the containers `chats`, `products` and `test` in your database.
* Copilot gets the answer Paris from `gpt-5.4-mini` through your Foundry endpoint.
* Only your lab account was used; no credentials were exposed or committed.

## Learning resources

* [Azure Cosmos DB role-based access control](https://learn.microsoft.com/en-us/azure/cosmos-db/role-based-access-control)
* [Azure OpenAI in Foundry Models with Microsoft Entra ID](https://learn.microsoft.com/en-us/azure/ai-services/openai/how-to/managed-identity)
