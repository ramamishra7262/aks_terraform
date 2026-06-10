#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# bootstrap-state.sh
# One-time setup: creates Terraform remote state backend + GitHub Actions
# OIDC federation so pipelines can authenticate to Azure without secrets.
# Run this ONCE before the first terraform apply.
# ═══════════════════════════════════════════════════════════════════════════════
set -euo pipefail

LOCATION="${1:-eastus}"
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)
GITHUB_ORG="ramamishra7262"
GITHUB_REPO="aks_terraform"

# ── Terraform state storage ───────────────────────────────────────────────────
RG="rg-terraform-state"
SA_NAME="stterraformstate001"
CONTAINER="tfstate"

echo "🔧 Creating Terraform remote state backend..."
az group create --name $RG --location $LOCATION --output none

az storage account create \
  --name $SA_NAME \
  --resource-group $RG \
  --location $LOCATION \
  --sku Standard_ZRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --https-only true \
  --output none

az storage container create \
  --name $CONTAINER \
  --account-name $SA_NAME \
  --auth-mode login \
  --output none

az storage account blob-service-properties update \
  --account-name $SA_NAME \
  --resource-group $RG \
  --enable-versioning true \
  --enable-delete-retention true \
  --delete-retention-days 30 \
  --output none

echo "✅ Terraform state backend ready: $SA_NAME/$CONTAINER"

# ── Service Principal for GitHub Actions OIDC ─────────────────────────────────
echo ""
echo "🔧 Creating GitHub Actions service principal with OIDC..."

SP_NAME="sp-github-aks-terraform"
SP=$(az ad sp create-for-rbac \
  --name $SP_NAME \
  --role Contributor \
  --scopes /subscriptions/$SUBSCRIPTION_ID \
  --output json)

CLIENT_ID=$(echo $SP | jq -r '.appId')
echo "✅ Service principal: $SP_NAME (client ID: $CLIENT_ID)"

# Grant additional permissions
az role assignment create \
  --assignee $CLIENT_ID \
  --role "User Access Administrator" \
  --scope /subscriptions/$SUBSCRIPTION_ID \
  --output none
echo "✅ Granted User Access Administrator (needed for role assignments)"

az role assignment create \
  --assignee $CLIENT_ID \
  --role "Storage Blob Data Contributor" \
  --scope /subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RG/providers/Microsoft.Storage/storageAccounts/$SA_NAME \
  --output none
echo "✅ Granted Storage Blob Data Contributor on state storage"

# ── OIDC federated credentials for GitHub Actions ────────────────────────────
echo ""
echo "🔧 Adding OIDC federated credentials..."

APP_OBJ_ID=$(az ad app show --id $CLIENT_ID --query id -o tsv)

# main branch push
az ad app federated-credential create \
  --id $APP_OBJ_ID \
  --parameters "{
    \"name\":\"github-main\",
    \"issuer\":\"https://token.actions.githubusercontent.com\",
    \"subject\":\"repo:${GITHUB_ORG}/${GITHUB_REPO}:ref:refs/heads/main\",
    \"audiences\":[\"api://AzureADTokenExchange\"]
  }" --output none

# PR events
az ad app federated-credential create \
  --id $APP_OBJ_ID \
  --parameters "{
    \"name\":\"github-pr\",
    \"issuer\":\"https://token.actions.githubusercontent.com\",
    \"subject\":\"repo:${GITHUB_ORG}/${GITHUB_REPO}:pull_request\",
    \"audiences\":[\"api://AzureADTokenExchange\"]
  }" --output none

# dev environment
az ad app federated-credential create \
  --id $APP_OBJ_ID \
  --parameters "{
    \"name\":\"github-env-dev\",
    \"issuer\":\"https://token.actions.githubusercontent.com\",
    \"subject\":\"repo:${GITHUB_ORG}/${GITHUB_REPO}:environment:dev\",
    \"audiences\":[\"api://AzureADTokenExchange\"]
  }" --output none

# prod environment
az ad app federated-credential create \
  --id $APP_OBJ_ID \
  --parameters "{
    \"name\":\"github-env-prod\",
    \"issuer\":\"https://token.actions.githubusercontent.com\",
    \"subject\":\"repo:${GITHUB_ORG}/${GITHUB_REPO}:environment:prod\",
    \"audiences\":[\"api://AzureADTokenExchange\"]
  }" --output none

echo "✅ OIDC federated credentials configured"

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo "═══════════════════════════════════════════════════════════"
echo "✅ Bootstrap complete!"
echo "═══════════════════════════════════════════════════════════"
echo ""
echo "Add the following GitHub Actions secrets to your repository:"
echo "  AZURE_CLIENT_ID       = $CLIENT_ID"
echo "  AZURE_TENANT_ID       = $TENANT_ID"
echo "  AZURE_SUBSCRIPTION_ID = $SUBSCRIPTION_ID"
echo "  AKS_ADMIN_GROUP_OBJECT_ID = <your AAD group object ID>"
echo "  DNS_ZONE_NAME         = <e.g. dev.example.com>"
echo "  GRAFANA_ADMIN_PASSWORD = <strong password>"
echo "  SLACK_WEBHOOK_URL     = <Slack incoming webhook>"
echo ""
echo "Also set repository environments: dev, prod"
echo "(Settings → Environments → add manual approval gate to prod)"
