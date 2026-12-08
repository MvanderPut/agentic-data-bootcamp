// Lab 06 (Cosmos DB agentic AI): one participant's serverless Cosmos DB account and Microsoft Foundry
// account with a chat and an embedding deployment. Converted from the agentic-ai-bootcamp-cosmosdb lab
// automation. Access is Microsoft Entra only: no keys, passwords or tokens are created or emitted.
targetScope = 'resourceGroup'

@export()
@sealed()
type modelDeployment = {
  name: string
  version: string
  sku: 'GlobalStandard' | 'Standard' | 'DataZoneStandard'
  @minValue(1)
  capacity: int
}

@description('Entra user object IDs of the participant (AllowedEntraUserIds). Each receives data-plane access to its own Cosmos DB database and Foundry account.')
@minLength(1)
param participantObjectIds string[]

@description('Optional participant number appended to the account names, e.g. 0010 gives cosmosdb-<unique>-0010 and foundry-<unique>-0010.')
@maxLength(8)
param participantNumber string = ''

@description('Optional seed for the random account name segment. Change it if a name is still reserved, e.g. by a soft-deleted Foundry account.')
param nameSeed string = ''

@description('Name of a Cosmos DB account this resource group already holds. A rerun keeps it, whatever naming scheme created it.')
param existingCosmosAccountName string = ''

@description('Name of a Foundry account this resource group already holds. A rerun keeps it, whatever naming scheme created it.')
param existingFoundryAccountName string = ''

@description('Cosmos DB database name that the participant selects.')
param databaseName string = 'cosmosbc'

@description('Region of all resources. Must follow the resource group so that region fallback of Invoke-MhhDeploymentWithRegionFallback works; do not hardcode it in a parameter file.')
param location string = resourceGroup().location

// gpt-4.1-mini, the lab's original model, is Deprecated: Microsoft no longer offers it to new customers.
// gpt-5.4-mini is GA with a listed retirement date of 2027-09-21 (checked November 2026).
@description('Chat deployment. Capacity is in model/SKU-specific quota units.')
param chatModel modelDeployment = {
  name: 'gpt-5.4-mini'
  version: '2026-03-17'
  sku: 'GlobalStandard'
  capacity: 10
}

@description('Embedding deployment. If changed, keep embeddingDimensions consistent with the embedding vectors your application requests.')
param embeddingModel modelDeployment = {
  name: 'text-embedding-3-small'
  version: '1'
  sku: 'GlobalStandard'
  capacity: 10
}

@description('Vector dimensions for the products container. Changing an existing container vector policy requires migration/recreation.')
@minValue(1)
@maxValue(4096)
param embeddingDimensions int = 1536

// Cosmos DB has no subdomain wildcards, so * covers localhost and every GitHub Codespaces address
// (https://<codespace>-5500.app.github.dev) for VS Code in the browser. Local auth is disabled, so every call
// still needs an Entra token.
@description('Browser origins allowed by Cosmos DB. CORS is not an authorization boundary.')
@minLength(1)
param corsOrigins string[] = ['*']

@description('Additional resource tags.')
param tags object = {}

var cosmosDataContributorRoleId = '00000000-0000-0000-0000-000000000002'
var openAiUserRoleId = '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd'

// Globally unique, but stable per subscription so reruns update the same accounts. With a participant number the
// hash is shared by all resource groups of the subscription and the number tells them apart; without one the
// resource group name keeps the names apart. Cosmos DB and Foundry share the same unique segment.
var uniqueSegment = empty(participantNumber)
  ? uniqueString(subscription().subscriptionId, resourceGroup().name, nameSeed)
  : uniqueString(subscription().subscriptionId, nameSeed)
var nameSuffix = empty(participantNumber) ? uniqueSegment : '${uniqueSegment}-${participantNumber}'
var cosmosName = empty(existingCosmosAccountName) ? 'cosmosdb-${nameSuffix}' : existingCosmosAccountName
var foundryName = empty(existingFoundryAccountName) ? 'foundry-${nameSuffix}' : existingFoundryAccountName
// SecurityControl=Ignore keeps the subscription's security automation from closing the Cosmos DB and Foundry firewalls.
var resourceTags = union(tags, { purpose: 'cosmosdb-bootcamp', SecurityControl: 'Ignore' })

resource cosmos 'Microsoft.DocumentDB/databaseAccounts@2024-11-15' = {
  name: cosmosName
  location: location
  kind: 'GlobalDocumentDB'
  tags: resourceTags
  properties: {
    databaseAccountOfferType: 'Standard'
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: true
    minimalTlsVersion: 'Tls12'
    locations: [
      {
        locationName: location
        failoverPriority: 0
        isZoneRedundant: false
      }
    ]
    capabilities: [
      { name: 'EnableServerless' }
      { name: 'EnableNoSQLVectorSearch' }
    ]
    consistencyPolicy: {
      defaultConsistencyLevel: 'Session'
    }
    cors: [
      {
        allowedOrigins: join(corsOrigins, ',')
        allowedHeaders: '*'
        exposedHeaders: '*'
        maxAgeInSeconds: 3600
      }
    ]
  }
}

resource database 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-11-15' = {
  parent: cosmos
  name: databaseName
  properties: {
    resource: {
      id: databaseName
    }
  }
}

resource chats 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-11-15' = {
  parent: database
  name: 'chats'
  properties: {
    resource: {
      id: 'chats'
      partitionKey: {
        kind: 'Hash'
        paths: ['/sessionId']
      }
    }
  }
}

// Container operations on one account are serialized.
resource products 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-11-15' = {
  parent: database
  name: 'products'
  dependsOn: [chats]
  properties: {
    resource: {
      id: 'products'
      partitionKey: {
        kind: 'Hash'
        paths: ['/category']
      }
      vectorEmbeddingPolicy: {
        vectorEmbeddings: [
          {
            path: '/embedding'
            dataType: 'float32'
            dimensions: embeddingDimensions
            distanceFunction: 'cosine'
          }
        ]
      }
      indexingPolicy: {
        indexingMode: 'consistent'
        includedPaths: [{ path: '/*' }]
        excludedPaths: [
          { path: '/embedding/*' }
          { path: '/"_etag"/?' }
        ]
        vectorIndexes: [
          {
            path: '/embedding'
            type: 'quantizedFlat'
          }
        ]
      }
    }
  }
}

resource scratch 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-11-15' = {
  parent: database
  name: 'test'
  dependsOn: [products]
  properties: {
    resource: {
      id: 'test'
      partitionKey: {
        kind: 'Hash'
        paths: ['/id']
      }
    }
  }
}

resource cosmosAccess 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2024-11-15' = [
  for principalId in participantObjectIds: {
    parent: cosmos
    name: guid(cosmos.id, principalId, cosmosDataContributorRoleId)
    dependsOn: [scratch]
    properties: {
      principalId: principalId
      roleDefinitionId: '${cosmos.id}/sqlRoleDefinitions/${cosmosDataContributorRoleId}'
      scope: '${cosmos.id}/dbs/${database.name}'
    }
  }
]

resource foundry 'Microsoft.CognitiveServices/accounts@2025-06-01' = {
  name: foundryName
  location: location
  kind: 'AIServices'
  tags: resourceTags
  properties: {
    customSubDomainName: foundryName
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: true
  }
  sku: {
    name: 'S0'
  }
}

resource chat 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundry
  name: chatModel.name
  sku: {
    name: chatModel.sku
    capacity: chatModel.capacity
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: chatModel.name
      version: chatModel.version
    }
    versionUpgradeOption: 'NoAutoUpgrade'
  }
}

// Model deployment writes on one Foundry account must run sequentially.
resource embeddings 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundry
  name: embeddingModel.name
  dependsOn: [chat]
  sku: {
    name: embeddingModel.sku
    capacity: embeddingModel.capacity
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: embeddingModel.name
      version: embeddingModel.version
    }
    versionUpgradeOption: 'NoAutoUpgrade'
  }
}

resource foundryAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for principalId in participantObjectIds: {
    scope: foundry
    name: guid(foundry.id, principalId, openAiUserRoleId)
    properties: {
      principalId: principalId
      principalType: 'User'
      roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', openAiUserRoleId)
    }
  }
]

output cosmosAccountName string = cosmos.name
output cosmosEndpoint string = cosmos.properties.documentEndpoint
output cosmosDatabase string = database.name
output foundryAccountName string = foundry.name
output foundryEndpoint string = 'https://${foundry.properties.customSubDomainName}.services.ai.azure.com'
output openAiEndpoint string = 'https://${foundry.properties.customSubDomainName}.openai.azure.com/'
output chatDeployment string = chat.name
output embeddingDeployment string = embeddings.name
output embeddingDimensions int = embeddingDimensions
