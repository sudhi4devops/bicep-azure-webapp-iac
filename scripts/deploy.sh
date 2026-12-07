#!/usr/bin/env bash
# Usage: ./scripts/deploy.sh <dev|prod> [location]
# Creates the resource group if needed, shows a what-if, then deploys.
set -euo pipefail

ENVIRONMENT="${1:?usage: deploy.sh <dev|prod> [location]}"
LOCATION="${2:-qatarcentral}"
RG="rg-orders-${ENVIRONMENT}"
DEPLOYMENT="orders-${ENVIRONMENT}-$(date +%Y%m%d%H%M%S)"

az group create --name "$RG" --location "$LOCATION" \
  --tags environment="$ENVIRONMENT" managedBy=bicep --output none

echo ">> what-if for $RG"
az deployment group what-if \
  --resource-group "$RG" \
  --template-file main.bicep \
  --parameters "params/${ENVIRONMENT}.bicepparam"

echo ">> deploying $DEPLOYMENT"
az deployment group create \
  --name "$DEPLOYMENT" \
  --resource-group "$RG" \
  --template-file main.bicep \
  --parameters "params/${ENVIRONMENT}.bicepparam" \
  --query properties.outputs \
  --output table
