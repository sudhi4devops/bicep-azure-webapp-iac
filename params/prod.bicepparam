using '../main.bicep'

param environment = 'prod'
param appServiceSku = 'P1v3'
param autoscaleMinInstances = 2
param autoscaleMaxInstances = 6
param sqlSku = 'S1'
param logRetentionDays = 90
param sqlAdminGroupObjectId = '00000000-0000-0000-0000-000000000000'
param sqlAdminGroupName = 'sg-sql-admins-prod'
