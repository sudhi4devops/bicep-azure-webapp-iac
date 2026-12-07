using '../main.bicep'

param environment = 'dev'
param appServiceSku = 'B1'
param sqlSku = 'Basic'
param logRetentionDays = 30
param sqlAdminGroupObjectId = '00000000-0000-0000-0000-000000000000'
param sqlAdminGroupName = 'sg-sql-admins-dev'
