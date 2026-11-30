# Solution 01: Connect to Cosmos DB and Foundry

**[Home](../Readme.md)** - [Next Challenge Solution](solution-02.md)

Duration: 20 minutes

## Prerequisites

Please ensure that you verified the [general prerequisites](../Readme.md#prerequisites) before continuing with this challenge.

### **Task 1: Prepare VS Code**

1. Create the folder `bootcamp-cosmosdb`, open it in VS Code and open Copilot chat.
2. Download [resources/copilot-instructions.md](../resources/copilot-instructions.md) from this lab's folder and save it as `.github/copilot-instructions.md` in your workspace. Install the Live Server extension (`code --install-extension ritwickdey.LiveServer`). Unzip `download-Student.zip` and copy `labs/06-cosmosdb-agentic-ai/resources/products.sample.json` into your folder; you need it in challenge 3.
3. Paste prompt 00d and fill in `CosmosEndpoint`, `CosmosDatabase`, `FoundryEndpoint` and `ChatDeploymentName` from your dashboard:

```text
Fill in the values from your lab dashboard. They are used in all remaining steps:
COSMOS_ENDPOINT = "https://cosmosdb-<<hash during bootcamp>>-<<your number>>.documents.azure.com:443/"
COSMOS_DATABASE = "cosmosbc"
FOUNDRY_ENDPOINT = "https://foundry-<<hash during bootcamp>>-<<your number>>.services.ai.azure.com"
CHAT_DEPLOYMENT = "gpt-5.4-mini"
```

Use the full endpoint URLs, not account names. `FOUNDRY_ENDPOINT` is the base URL without a trailing slash or `/openai` suffix. Reuse these endpoints, `COSMOS_DATABASE` and `CHAT_DEPLOYMENT` in all remaining challenges.

### **Task 2: Discuss the constitution and sign in**

1. Paste prompts 01 and 02. Copilot asks you to sign in to the Azure CLI with the lab account from your dashboard; run `az login` yourself and never paste the password into the chat.

```text
Read the constitution in folder .github. Discuss its main choices and trade-offs with me. Don't deploy anything yet.
```

```text
Ask me to sign in to the Azure CLI myself with my lab account (az login). Never ask for, show or store my password. In the remaining of the hackathon, this account will be used to authenticate to Azure and the Foundry and Cosmos DB endpoints. Don't output other users in the chat.
```

💡 The browser-only architecture is a deliberate hackathon shortcut. In production, a backend would hold the Azure access.

### **Task 3: Check connectivity**

1. Paste prompt 03: Copilot lists `chats`, `products` and `test` in your database.

```text
Check for connectivity to Cosmos DB endpoint <COSMOS_ENDPOINT from 00d> and db name "<COSMOS_DATABASE from 00d>". List all containers in database.
```

2. Paste prompt 04: Copilot asks your chat deployment (`gpt-5.4-mini`) for the capital of France and prints the answer (Paris).

```text
Check for connectivity to Foundry endpoint <FOUNDRY_ENDPOINT from 00d> by asking what is the capital of France using model deployment "<CHAT_DEPLOYMENT from 00d>". Use the Entra token with audience https://cognitiveservices.azure.com
```

🔑 **On 401/403** wait a few minutes for RBAC propagation and retry once; the constitution tells Copilot to stop and ask after that.

You successfully completed challenge 1! 🚀🚀🚀
