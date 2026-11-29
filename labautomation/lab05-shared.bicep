// Lab 05 (AI-assisted database engineering): the shared environment every participant investigates.
// One deliberately slow workload per engine: Azure SQL Database, Azure Database for PostgreSQL flexible
// server and Azure Cosmos DB for NoSQL. Every data plane uses Microsoft Entra ID; no passwords or account
// keys are created. Adapted from the db-ai-engineering-bootcamp infra: global-event-deploy.ps1 deploys it
// once per event, the organizer group administers the databases and participants get read-only access.
targetScope = 'resourceGroup'

@description('Azure region. Must support Database Hub performance monitoring (for example westeurope or swedencentral).')
param location string = resourceGroup().location

@description('Region overrides per engine. Regional capacity restrictions are common, so each engine can be placed separately.')
param sqlLocation string = location
param postgresLocation string = location
param cosmosLocation string = location

@description('Short prefix for resource names.')
@maxLength(8)
param prefix string = 'dbai'

@description('Object ID of the organizer Entra security group: Entra admin on SQL and PostgreSQL, Cosmos DB data contributor.')
param organizerGroupObjectId string

@description('Display name of the organizer group. PostgreSQL uses it as the role name organizers sign in with.')
@minLength(1)
param organizerGroupName string

@description('Entra object IDs of every event participant. Each gets Cosmos DB Built-in Data Reader on the account.')
param participantObjectIds string[] = []

@description('Client IPv4 addresses or CIDR ranges allowed to reach the databases, or "*" for every public IPv4 address. Entra sign-in is still required.')
@minLength(1)
param clientIpRanges string[]

@description('Azure SQL Database compute. Serverless pauses itself when nobody is connected (only storage is billed) and resumes on the next login.')
param sqlServerless bool = true

@description('Azure SQL Database vCores: the maximum for serverless, the fixed size for provisioned.')
@allowed([
  2
  4
])
param sqlVCores int = 2

@description('Minutes without connections before a serverless database pauses (15-10080, or -1 to never pause).')
param sqlAutoPauseDelayMinutes int = 60

@description('PostgreSQL flexible server SKU and tier. Query Store needs General Purpose or Memory Optimized; Burstable does not support it.')
param postgresSkuName string = 'Standard_D2ds_v5'
param postgresSkuTier string = 'GeneralPurpose'

@description('Manual throughput per Cosmos DB container (RU/s).')
@minValue(400)
param cosmosContainerThroughput int = 400

@description('Apply the Cosmos DB free tier (first 1,000 RU/s and 25 GB free). Only one account per subscription can use it, and it can only be set when the account is created.')
param cosmosFreeTier bool = false

@description('Tags applied to every resource, including the bootcamp tags the organizer lifecycle script filters on.')
param tags object = {}

// Names include the engine's region so a failed attempt in a capacity-restricted region never blocks a retry elsewhere.
var sqlServerName = toLower('sql-${prefix}-${uniqueString(resourceGroup().id, sqlLocation)}')
var postgresServerName = toLower('psql-${prefix}-${uniqueString(resourceGroup().id, postgresLocation)}')
var cosmosAccountName = toLower('cosmos-${prefix}-${uniqueString(resourceGroup().id, cosmosLocation)}')
// SecurityControl=Ignore keeps managed-tenant security automation from closing the public endpoints.
var allTags = union({ workload: 'db-ai-engineering-bootcamp', SecurityControl: 'Ignore' }, tags)

var allowAllClients = contains(clientIpRanges, '*')
var explicitRanges = filter(clientIpRanges, ip => ip != '*')
// "a.b.c.d" or "a.b.c.d/nn" are both accepted for Cosmos DB; SQL and PostgreSQL need start/end.
var ipRules = allowAllClients
  ? [
      {
        name: 'allow-all-ipv4'
        start: '0.0.0.0'
        end: '255.255.255.255'
      }
    ]
  : map(range(0, length(explicitRanges)), i => {
      name: 'allow-${i}'
      start: contains(explicitRanges[i], '/') ? parseCidr(explicitRanges[i]).firstUsable : explicitRanges[i]
      end: contains(explicitRanges[i], '/') ? parseCidr(explicitRanges[i]).lastUsable : explicitRanges[i]
    })
// An empty Cosmos DB IP filter accepts every network.
var cosmosIpRules = allowAllClients ? [] : map(explicitRanges, ip => { ipAddressOrRange: ip })

// ---------------------------------------------------------------- Azure SQL Database
resource sqlServer 'Microsoft.Sql/servers@2023-08-01-preview' = {
  name: sqlServerName
  location: sqlLocation
  tags: allTags
  properties: {
    minimalTlsVersion: '1.2'
    publicNetworkAccess: 'Enabled'
    administrators: {
      administratorType: 'ActiveDirectory'
      azureADOnlyAuthentication: true
      login: organizerGroupName
      sid: organizerGroupObjectId
      tenantId: tenant().tenantId
      principalType: 'Group'
    }
  }
}

resource sqlFirewall 'Microsoft.Sql/servers/firewallRules@2023-08-01-preview' = [for rule in ipRules: {
  parent: sqlServer
  name: rule.name
  properties: {
    startIpAddress: rule.start
    endIpAddress: rule.end
  }
}]

resource sqlDatabase 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: 'checkoutdb'
  location: sqlLocation
  tags: allTags
  sku: {
    name: sqlServerless ? 'GP_S_Gen5' : 'GP_Gen5'
    tier: 'GeneralPurpose'
    family: 'Gen5'
    capacity: sqlVCores
  }
  properties: union({
    maxSizeBytes: 5368709120
    requestedBackupStorageRedundancy: 'Local'
    zoneRedundant: false
  }, sqlServerless ? {
    autoPauseDelay: sqlAutoPauseDelayMinutes
    minCapacity: json('0.5')
  } : {})
}

// ---------------------------------------------------------------- Azure Database for PostgreSQL
resource postgres 'Microsoft.DBforPostgreSQL/flexibleServers@2024-08-01' = {
  name: postgresServerName
  location: postgresLocation
  tags: allTags
  sku: {
    name: postgresSkuName
    tier: postgresSkuTier
  }
  properties: {
    version: '16'
    storage: {
      storageSizeGB: 32
      autoGrow: 'Disabled'
    }
    authConfig: {
      activeDirectoryAuth: 'Enabled'
      passwordAuth: 'Disabled'
      tenantId: tenant().tenantId
    }
    network: {
      publicNetworkAccess: 'Enabled'
    }
    highAvailability: {
      mode: 'Disabled'
    }
    backup: {
      backupRetentionDays: 7
      geoRedundantBackup: 'Disabled'
    }
  }
}

resource postgresAdmin 'Microsoft.DBforPostgreSQL/flexibleServers/administrators@2024-08-01' = {
  parent: postgres
  name: organizerGroupObjectId
  properties: {
    principalType: 'Group'
    principalName: organizerGroupName
    tenantId: tenant().tenantId
  }
}

resource postgresFirewall 'Microsoft.DBforPostgreSQL/flexibleServers/firewallRules@2024-08-01' = [for rule in ipRules: {
  parent: postgres
  name: rule.name
  properties: {
    startIpAddress: rule.start
    endIpAddress: rule.end
  }
  dependsOn: [
    postgresAdmin
  ]
}]

// Server parameters are applied one at a time; PostgreSQL rejects concurrent configuration updates.
resource pgExtensions 'Microsoft.DBforPostgreSQL/flexibleServers/configurations@2024-08-01' = {
  parent: postgres
  name: 'azure.extensions'
  properties: {
    value: 'PG_STAT_STATEMENTS,HYPOPG'
    source: 'user-override'
  }
  dependsOn: [
    postgresFirewall
  ]
}

resource pgStatTrack 'Microsoft.DBforPostgreSQL/flexibleServers/configurations@2024-08-01' = {
  parent: postgres
  name: 'pg_stat_statements.track'
  properties: {
    value: 'top'
    source: 'user-override'
  }
  dependsOn: [
    pgExtensions
  ]
}

resource pgIoTiming 'Microsoft.DBforPostgreSQL/flexibleServers/configurations@2024-08-01' = {
  parent: postgres
  name: 'track_io_timing'
  properties: {
    value: 'on'
    source: 'user-override'
  }
  dependsOn: [
    pgStatTrack
  ]
}

resource pgQueryStore 'Microsoft.DBforPostgreSQL/flexibleServers/configurations@2024-08-01' = {
  parent: postgres
  name: 'pg_qs.query_capture_mode'
  properties: {
    value: 'top'
    source: 'user-override'
  }
  dependsOn: [
    pgIoTiming
  ]
}

resource pgDatabase 'Microsoft.DBforPostgreSQL/flexibleServers/databases@2024-08-01' = {
  parent: postgres
  name: 'checkout'
  properties: {
    charset: 'UTF8'
    collation: 'en_US.utf8'
  }
  dependsOn: [
    pgQueryStore
  ]
}

// ---------------------------------------------------------------- Azure Cosmos DB for NoSQL
resource cosmos 'Microsoft.DocumentDB/databaseAccounts@2024-11-15' = {
  name: cosmosAccountName
  location: cosmosLocation
  tags: allTags
  kind: 'GlobalDocumentDB'
  properties: {
    databaseAccountOfferType: 'Standard'
    enableFreeTier: cosmosFreeTier
    disableLocalAuth: true
    publicNetworkAccess: 'Enabled'
    ipRules: cosmosIpRules
    consistencyPolicy: {
      defaultConsistencyLevel: 'Session'
    }
    locations: [
      {
        locationName: cosmosLocation
        failoverPriority: 0
        isZoneRedundant: false
      }
    ]
  }
}

resource cosmosDb 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-11-15' = {
  parent: cosmos
  name: 'checkout'
  properties: {
    resource: {
      id: 'checkout'
    }
  }
}

// Baseline container: default (all-paths) indexing, no composite indexes.
resource ordersContainer 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-11-15' = {
  parent: cosmosDb
  name: 'orders'
  properties: {
    resource: {
      id: 'orders'
      partitionKey: {
        paths: [
          '/customerId'
        ]
        kind: 'Hash'
        version: 2
      }
    }
    options: {
      throughput: cosmosContainerThroughput
    }
  }
}

// "Staged change" container: same data, composite index for the dashboard query.
resource ordersTunedContainer 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-11-15' = {
  parent: cosmosDb
  name: 'orders_tuned'
  dependsOn: [
    ordersContainer
  ]
  properties: {
    resource: {
      id: 'orders_tuned'
      partitionKey: {
        paths: [
          '/customerId'
        ]
        kind: 'Hash'
        version: 2
      }
      indexingPolicy: {
        indexingMode: 'consistent'
        automatic: true
        includedPaths: [
          {
            path: '/*'
          }
        ]
        excludedPaths: [
          {
            path: '/"_etag"/?'
          }
        ]
        compositeIndexes: [
          [
            {
              path: '/status'
              order: 'ascending'
            }
            {
              path: '/orderDay'
              order: 'ascending'
            }
            {
              path: '/total'
              order: 'descending'
            }
          ]
        ]
      }
    }
    options: {
      throughput: cosmosContainerThroughput
    }
  }
}

var cosmosDataReader = '00000000-0000-0000-0000-000000000001'
var cosmosDataContributor = '00000000-0000-0000-0000-000000000002'

resource cosmosOrganizerRole 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2024-11-15' = {
  parent: cosmos
  name: guid(cosmos.id, organizerGroupObjectId, cosmosDataContributor)
  dependsOn: [
    ordersTunedContainer
  ]
  properties: {
    principalId: organizerGroupObjectId
    roleDefinitionId: '${cosmos.id}/sqlRoleDefinitions/${cosmosDataContributor}'
    scope: cosmos.id
  }
}

// Participants read items and run queries; they cannot write. Assignments on one account are serialized.
@batchSize(1)
resource cosmosParticipantRoles 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2024-11-15' = [for principalId in participantObjectIds: {
  parent: cosmos
  name: guid(cosmos.id, principalId, cosmosDataReader)
  dependsOn: [
    cosmosOrganizerRole
  ]
  properties: {
    principalId: principalId
    roleDefinitionId: '${cosmos.id}/sqlRoleDefinitions/${cosmosDataReader}'
    scope: cosmos.id
  }
}]

output tenantId string = tenant().tenantId
output sqlServerFqdn string = sqlServer.properties.fullyQualifiedDomainName
output sqlServerName string = sqlServer.name
output sqlDatabaseName string = sqlDatabase.name
output postgresServerFqdn string = postgres.properties.fullyQualifiedDomainName
output postgresServerName string = postgres.name
output postgresDatabaseName string = pgDatabase.name
output cosmosEndpoint string = cosmos.properties.documentEndpoint
output cosmosAccountName string = cosmos.name
output cosmosDatabaseName string = cosmosDb.name
