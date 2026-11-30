# Challenge 03: Build the product store with RAG

**[Home](../Readme.md)** - [Previous Challenge](challenge-02.md) - [Next Challenge](challenge-04.md)

## Goal

Vectorize the product catalog into Cosmos DB and use it to answer questions with retrieval-augmented generation (RAG).

## Prompts

Copy [products.sample.json](../resources/products.sample.json) into your bootcamp workspace. Paste these prompts from [prompt.txt](../resources/prompt.txt) one at a time, reusing `COSMOS_ENDPOINT`, `COSMOS_DATABASE` and `FOUNDRY_ENDPOINT` from 00d for the import, admin page and RAG.

```text
08. Vectorize the product file in products.sample.json and add this to products container in Cosmos DB at <COSMOS_ENDPOINT from 00d>, database "<COSMOS_DATABASE from 00d>". Use embeddingsmodel "text-embedding-3-small" in Foundry endpoint <FOUNDRY_ENDPOINT from 00d>
```

```text
09. Create a CosmosDBadmin.html that gives me an overview of the chats and products containers and how they are configured
```

Verify the imported products and admin page before connecting RAG.

```text
10. Connect index.html GUI to vectorized Cosmos DB container such that I can ask questions
```

## Success criteria

* Each imported product has a 1536-dimensional `embedding` in `products`.
* `CosmosDBadmin.html` shows the `chats` and `products` containers and their configuration.
* Catalog answers use retrieved products; follow-ups and chat history still work.
* Browser checks pass, queries are bounded, errors are visible, and text and credentials remain safe.

## Learning resources

* [Vector search in Azure Cosmos DB for NoSQL](https://learn.microsoft.com/en-us/azure/cosmos-db/nosql/vector-search)
* [Embeddings with Azure OpenAI](https://learn.microsoft.com/en-us/azure/ai-services/openai/how-to/embeddings)
