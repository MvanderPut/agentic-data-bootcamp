// Lab 00 for one participant: everything the bootcamp needs in the participant's resource group.
// deploy-lab.ps1 deploys it with the MicroHack region-fallback helper (first run) or in place (rerun),
// then creates the Fabric workspace, sets participant access and pauses the capacity.
targetScope = 'resourceGroup'

@description('Region of every resource. Follows the resource group so that platform region fallback works.')
param location string = resourceGroup().location

@description('Fabric capacity name, stable per participant.')
@minLength(3)
@maxLength(63)
param capacityName string

@description('Capacity administrators: the deploying identity only. Participants are never capacity administrators.')
@minLength(1)
param capacityAdministrators string[]

@description('Participant Entra user object IDs (AllowedEntraUserIds).')
@minLength(1)
param participantObjectIds string[]

@description('Bootcamp, event and component tags. The organizer lifecycle script finds resources by them.')
param tags object = {}

@description('Optional seed for the Lab 06 account names; change it only if a soft-deleted name blocks a redeployment.')
param lab06NameSeed string = ''

@description('Trailing number of the participant\'s resource group (rg-labuser-0010 gives 0010): the Lab 06 account names end with it.')
@maxLength(8)
param lab06ParticipantNumber string = ''

@description('Cosmos DB account the resource group already holds; a rerun keeps its name.')
param lab06ExistingCosmosAccountName string = ''

@description('Foundry account the resource group already holds; a rerun keeps its name.')
param lab06ExistingFoundryAccountName string = ''

module fabric 'modules/fabric-capacity.bicep' = {
  name: 'bootcamp-fabric-capacity'
  params: {
    location: location
    capacityName: capacityName
    capacityAdministrators: capacityAdministrators
    tags: union(tags, { 'bootcamp-component': 'participant-capacity' })
  }
}

module lab06 'modules/lab06-cosmos-foundry.bicep' = {
  name: 'bootcamp-lab06'
  params: {
    location: location
    participantObjectIds: participantObjectIds
    nameSeed: lab06NameSeed
    participantNumber: lab06ParticipantNumber
    existingCosmosAccountName: lab06ExistingCosmosAccountName
    existingFoundryAccountName: lab06ExistingFoundryAccountName
    tags: union(tags, { 'bootcamp-component': 'lab06' })
  }
}

output capacityName string = fabric.outputs.capacityName
output capacityResourceId string = fabric.outputs.capacityResourceId
output capacityLocation string = fabric.outputs.location
output cosmosAccountName string = lab06.outputs.cosmosAccountName
output cosmosEndpoint string = lab06.outputs.cosmosEndpoint
output cosmosDatabase string = lab06.outputs.cosmosDatabase
output foundryEndpoint string = lab06.outputs.foundryEndpoint
output openAiEndpoint string = lab06.outputs.openAiEndpoint
output chatDeployment string = lab06.outputs.chatDeployment
output embeddingDeployment string = lab06.outputs.embeddingDeployment
output embeddingDimensions int = lab06.outputs.embeddingDimensions
