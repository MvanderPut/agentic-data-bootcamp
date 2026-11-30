# Challenge 02: Build the chat app

**[Home](../Readme.md)** - [Previous Challenge](challenge-01.md) - [Next Challenge](challenge-03.md)

## Goal

Build a simple chat GUI, first with a mock bot and then connected to the real LLM, with the conversation history stored in Cosmos DB.

## Prompts

Paste these prompts from [prompt.txt](../resources/prompt.txt) one at a time. Test the mock chat before connecting live services.

```text
05. Create new folder chatapp where all files shall be deployed
```

```text
06. Create a simple chat GUI with a mock bot in folder chatapp. Give me back URL that I can use in my browser.
```

Use Live Server only. If Copilot cannot start it, open `chatapp/index.html` with Live Server yourself and share the URL. Nothing is deployed to Azure.

```text
07. Connect the chat to the real LLM at <FOUNDRY_ENDPOINT from 00d> and keep the conversation history in Cosmos DB at <COSMOS_ENDPOINT from 00d>, database "<COSMOS_DATABASE from 00d>".
```

## Success criteria

* Mock and live chat work in the browser, with clear mode and error messages.
* Real answers and follow-ups work, and history is stored in `chats`.
* Keyboard access and a 400 px-wide screen work; stopping keeps partial answers without empty assistant messages.
* Text is rendered safely, credentials stay git-ignored, and Copilot summarizes changes and checks.

## Learning resources

* [Azure Cosmos DB for NoSQL REST API](https://learn.microsoft.com/en-us/rest/api/cosmos-db/)
* [Azure OpenAI chat completions](https://learn.microsoft.com/en-us/azure/ai-services/openai/reference)
