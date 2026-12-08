# Solution 06: Cosmos DB agentic AI

**[Home](../Readme.md)** - [Previous Solution](solution-05.md)

Each of the lab's challenges contains its prompts, ready to paste into Copilot chat, and the expected
result in its success criteria:

* [Connect to Cosmos DB and Foundry](../labs/06-cosmosdb-agentic-ai/challenges/challenge-01.md): prompts 01-04
* [Build the chat app](../labs/06-cosmosdb-agentic-ai/challenges/challenge-02.md): prompts 05-06
* [Build the product store with RAG](../labs/06-cosmosdb-agentic-ai/challenges/challenge-03.md): prompts 07-08
* [Make it look like a real store](../labs/06-cosmosdb-agentic-ai/challenges/challenge-04.md): prompts 09-10

Common issues:

* **CORS errors in the browser:** the page is not on `http://localhost:5500` or `http://127.0.0.1:5500`.
  Open it through Live Server, not `file://`; in a Codespace, use VS Code desktop and check the **Ports**
  tab shows `localhost:5500`.
* **401 or 403:** sign in again with `az login --use-device-code` and your lab account; new role
  assignments can take a few minutes to propagate.
