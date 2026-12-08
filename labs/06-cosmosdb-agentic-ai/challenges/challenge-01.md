# Challenge 01: Connect to Cosmos DB and Foundry

**[Home](../Readme.md)** - [Next Challenge](challenge-02.md)

## Goal

Set up VS Code with GitHub Copilot, agree on the guardrails in the constitution and verify that you can reach your own Cosmos DB account and Foundry model endpoint with your Entra identity. All materials are in the lab folder `labs/06-cosmosdb-agentic-ai` of the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp/tree/main/labs/06-cosmosdb-agentic-ai) and the Student ZIP.

We recommend running this lab in a GitHub Codespace, which has GitHub Copilot, Live Server and the Azure CLI preinstalled:

1. On the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp), select **Code** > **Codespaces** > **Create codespace on main** and wait for setup to finish.
2. Open the codespace in Visual Studio Code desktop: open the Command Palette (`F1`) and run **Codespaces: Open in VS Code Desktop**. Your Cosmos DB account accepts browser calls only from `http://localhost:5500` and `http://127.0.0.1:5500`, the address VS Code desktop forwards Live Server to; VS Code in the browser uses a `*.app.github.dev` address that Cosmos DB blocks.
3. Select **File** > **Open Folder…**, enter `/workspaces/agentic-data-bootcamp/labs/06-cosmosdb-agentic-ai/` and select **OK**. Copilot reads the constitution in `.github` only when this lab folder is open.
4. Open a terminal (**Terminal** > **New Terminal**). You sign in there in prompt 02 with `az login --use-device-code`: open https://microsoft.com/devicelogin in a private browser window, enter the code and sign in with the lab account from your dashboard.

Without a Codespace, open the same lab folder from the Student ZIP in Visual Studio Code on your own machine, with GitHub Copilot and the Azure CLI installed. The steps below prepare your Visual Studio Code.

## Prepare Visual Studio Code

### 1. Install Live Server

The chat app runs in your browser and needs a local web server. In a Codespace, Live Server is preinstalled, so you can skip the command below. Otherwise, install the Live Server extension (`ritwickdey.LiveServer`) from the terminal:

```text
code --install-extension ritwickdey.LiveServer
```

Check that it works: right-click `bootcamp_chatapp/helloworld.html` and choose **Open with Live Server**. Installing the extension does not start the server. The page must open on `http://127.0.0.1:5500` or `http://localhost:5500`; in a Codespace, open it from the **Ports** tab (port 5500) if no browser opens.

### 2. Fill in the connection settings

In `bootcamp_chatapp/connection.txt`, set `COSMOS_ENDPOINT` and `FOUNDRY_ENDPOINT` to the `CosmosEndpoint` and `FoundryEndpoint` values from your lab dashboard (they replace `<<hash during bootcamp>>` and `<<your number>>`). Check that `COSMOS_DATABASE`, `CHAT_DEPLOYMENT` and `EMBEDDING_DEPLOYMENT` match `CosmosDatabase`, `ChatDeploymentName` and `EmbeddingDeploymentName` on the dashboard.

## Prompts

### Agree and sign in (prompts 01-02)

```text
01. Read the constitution in folder .github. Discuss its main choices and trade-offs with me. Don't deploy anything yet.
```

```text
02. Prompt me to sign in to Azure myself with my lab account, using az login --use-device-code in the terminal. For the rest of the hackathon, use only this account to authenticate to Azure and to the Foundry and Cosmos DB endpoints. Don't output other users in the chat. Never ask for, save or print my password.
```

### Check connectivity (prompts 03-04)

```text
03. Check for connectivity to the Cosmos DB endpoint and database name (COSMOS_ENDPOINT and COSMOS_DATABASE) in connection.txt. Use the Entra token with audience https://cosmos.azure.com. List all containers in the database.
```

```text
04. Check for connectivity to the Foundry endpoint (FOUNDRY_ENDPOINT) in connection.txt by asking what is the capital of France using the model deployment CHAT_DEPLOYMENT from connection.txt. Use the Entra token with audience https://cognitiveservices.azure.com
```

On 401/403, retry at most once, then stop and ask. Do not switch identities.

## Success criteria

* The constitution is present in `.github` and discussed, and Live Server is installed.
* Copilot lists the containers `chats`, `products` and `test` in your database.
* Copilot gets the answer Paris from your chat model (`CHAT_DEPLOYMENT`, `gpt-5.4-mini`) through your Foundry endpoint.
* Only your lab account was used; no credentials were exposed or committed.

## Learning resources

* [Azure Cosmos DB role-based access control](https://learn.microsoft.com/en-us/azure/cosmos-db/role-based-access-control)
* [Azure OpenAI in Foundry Models with Microsoft Entra ID](https://learn.microsoft.com/en-us/azure/ai-services/openai/how-to/managed-identity)
