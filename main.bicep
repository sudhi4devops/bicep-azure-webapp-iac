// Web application platform: App Service + Azure SQL + Key Vault + Application Insights
targetScope = 'resourceGroup'

@description('Environment name')
@allowed([
  'dev'
  'staging'
  'prod'
])
param environment string

@description('Workload name used in resource names')
@maxLength(10)
param workload string = 'orders'

param location string = resourceGroup().location

@description('App Service plan SKU')
param appServiceSku string

@description('Azure SQL database SKU')
param sqlSku string

@description('Object ID of the Entra ID group that administers SQL')
param sqlAdminGroupObjectId string

@description('Display name of that Entra ID group')
param sqlAdminGroupName string

@description('Minimum App Service plan instances when autoscale is on (prod only)')
@minValue(1)
@maxValue(30)
param autoscaleMinInstances int = 2

@description('Maximum App Service plan instances when autoscale is on (prod only)')
@minValue(1)
@maxValue(30)
param autoscaleMaxInstances int = 5

@description('Log retention in days')
param logRetentionDays int

var namePrefix = '${workload}-${environment}'
var uniqueSuffix = take(uniqueString(resourceGroup().id), 6)
var tags = {
  environment: environment
  workload: workload
  managedBy: 'bicep'
}

module monitoring 'modules/monitoring.bicep' = {
  name: 'monitoring'
  params: {
    namePrefix: namePrefix
    location: location
    retentionInDays: logRetentionDays
    tags: tags
  }
}

module keyVault 'modules/keyvault.bicep' = {
  name: 'keyvault'
  params: {
    name: 'kv-${take(namePrefix, 14)}-${uniqueSuffix}'
    location: location
    tags: tags
    workspaceId: monitoring.outputs.workspaceId
  }
}

module sql 'modules/sql.bicep' = {
  name: 'sql'
  params: {
    serverName: 'sql-${namePrefix}-${uniqueSuffix}'
    databaseName: '${workload}db'
    location: location
    tags: tags
    skuName: sqlSku
    aadAdminObjectId: sqlAdminGroupObjectId
    aadAdminLogin: sqlAdminGroupName
  }
}

module webApp 'modules/webapp.bicep' = {
  name: 'webapp'
  params: {
    namePrefix: '${namePrefix}-${uniqueSuffix}'
    location: location
    tags: tags
    skuName: appServiceSku
    enableStagingSlot: environment == 'prod'
    enableAutoscale: environment == 'prod'
    autoscaleMinInstances: autoscaleMinInstances
    autoscaleMaxInstances: autoscaleMaxInstances
    appInsightsConnectionString: monitoring.outputs.appInsightsConnectionString
    keyVaultUri: keyVault.outputs.uri
    sqlServerFqdn: sql.outputs.serverFqdn
    sqlDatabaseName: sql.outputs.databaseName
  }
}

module webAppKeyVaultAccess 'modules/roleAssignment.bicep' = {
  name: 'webapp-keyvault-access'
  params: {
    keyVaultName: keyVault.outputs.name
    principalId: webApp.outputs.principalId
  }
}

output webAppUrl string = 'https://${webApp.outputs.defaultHostName}'
output keyVaultName string = keyVault.outputs.name
output sqlServerFqdn string = sql.outputs.serverFqdn
