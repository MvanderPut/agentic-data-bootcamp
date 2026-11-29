// One participant's dedicated Fabric capacity. The Fabric workspace is not an ARM resource:
// deploy-lab.ps1 creates it through the Fabric REST API and assigns it to this capacity.

@description('Azure region. Defaults to the resource group location so it follows the region-fallback helper.')
param location string = resourceGroup().location

@description('Capacity name: 3-63 characters, lowercase letters and digits, starting with a letter. Stable per participant.')
@minLength(3)
@maxLength(63)
param capacityName string

@description('Fabric capacity SKU. Every lab is sized for one participant on an F2; a larger SKU is a reviewed change, never a silent upsize.')
@allowed([
  'F2'
])
param skuName string = 'F2'

@description('Capacity administrators: a UPN for a user or an object ID for a service principal. Participants are never capacity administrators.')
@minLength(1)
param capacityAdministrators string[]

@description('Resource tags, including the bootcamp tags the organizer lifecycle script filters on.')
param tags object = {}

resource capacity 'Microsoft.Fabric/capacities@2023-11-01' = {
  name: capacityName
  location: location
  tags: tags
  sku: {
    name: skuName
    tier: 'Fabric'
  }
  properties: {
    administration: {
      members: capacityAdministrators
    }
  }
}

output capacityName string = capacity.name
output capacityResourceId string = capacity.id
output location string = capacity.location
output skuName string = capacity.sku.name
