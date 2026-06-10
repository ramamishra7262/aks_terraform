# ═══════════════════════════════════════════════════════════════════════════════
# Role Assignments — all RBAC wiring in one auditable place
# ═══════════════════════════════════════════════════════════════════════════════

# ── 1. AKS kubelet identity → ACR (AcrPull) ───────────────────────────────────
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = var.aks_kubelet_identity_object_id
  description          = "AKS kubelet pulls container images from ACR without credentials"
}

# ── 2. AKS identity → VNet (Network Contributor) ─────────────────────────────
resource "azurerm_role_assignment" "aks_vnet_network_contributor" {
  scope                = var.vnet_id
  role_definition_name = "Network Contributor"
  principal_id         = var.aks_identity_object_id
  description          = "AKS manages VNet resources (LBs, IPs, NICs)"
}

# ── 3. AKS identity → Resource Group (Contributor) ───────────────────────────
resource "azurerm_role_assignment" "aks_rg_contributor" {
  scope                = var.resource_group_id
  role_definition_name = "Contributor"
  principal_id         = var.aks_identity_object_id
  description          = "AKS manages resources in its resource group"
}

# ── 4. AKS kubelet → Key Vault Secrets User ──────────────────────────────────
# Required for Key Vault CSI driver to mount secrets as volumes in pods
resource "azurerm_role_assignment" "aks_kv_secrets_user" {
  scope                = var.key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.aks_kubelet_identity_object_id
  description          = "AKS pods read secrets via Key Vault CSI driver"
}

# ── 5. AKS kubelet → Storage Blob Data Contributor ───────────────────────────
# Required for Velero backups and Azure Blob PVC driver
resource "azurerm_role_assignment" "aks_storage_blob_contributor" {
  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.aks_kubelet_identity_object_id
  description          = "AKS reads/writes blob storage (Velero backups, Blob PVCs)"
}

# ── 6. ExternalDNS Workload Identity ─────────────────────────────────────────
resource "azurerm_user_assigned_identity" "external_dns" {
  name                = "mi-external-dns-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  location            = var.location
}

# Federated credential — allows external-dns K8s SA to assume this MI via OIDC
resource "azurerm_federated_identity_credential" "external_dns" {
  name                = "fic-external-dns-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  parent_id           = azurerm_user_assigned_identity.external_dns.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:external-dns:external-dns"
}

resource "azurerm_role_assignment" "external_dns_zone_contributor" {
  scope                = "/subscriptions/${var.subscription_id}/resourceGroups/${split("/", var.resource_group_id)[4]}/providers/Microsoft.Network/dnszones/${var.dns_zone_name}"
  role_definition_name = "DNS Zone Contributor"
  principal_id         = azurerm_user_assigned_identity.external_dns.principal_id
  description          = "ExternalDNS manages DNS A/CNAME records in the public zone"
}

# ── 7. cert-manager Workload Identity ────────────────────────────────────────
resource "azurerm_user_assigned_identity" "cert_manager" {
  name                = "mi-cert-manager-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  location            = var.location
}

resource "azurerm_federated_identity_credential" "cert_manager" {
  name                = "fic-cert-manager-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  parent_id           = azurerm_user_assigned_identity.cert_manager.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:cert-manager:cert-manager"
}

resource "azurerm_role_assignment" "cert_manager_dns_contributor" {
  scope                = "/subscriptions/${var.subscription_id}/resourceGroups/${split("/", var.resource_group_id)[4]}/providers/Microsoft.Network/dnszones/${var.dns_zone_name}"
  role_definition_name = "DNS Zone Contributor"
  principal_id         = azurerm_user_assigned_identity.cert_manager.principal_id
  description          = "cert-manager creates DNS TXT records for ACME DNS-01 challenge"
}

# ── 8. Velero Workload Identity ───────────────────────────────────────────────
resource "azurerm_user_assigned_identity" "velero" {
  name                = "mi-velero-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  location            = var.location
}

resource "azurerm_federated_identity_credential" "velero" {
  name                = "fic-velero-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  parent_id           = azurerm_user_assigned_identity.velero.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:velero:velero"
}

resource "azurerm_role_assignment" "velero_storage" {
  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.velero.principal_id
  description          = "Velero reads/writes cluster backups to blob storage"
}

resource "azurerm_role_assignment" "velero_rg_contributor" {
  scope                = var.resource_group_id
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.velero.principal_id
  description          = "Velero manages disk snapshots for PV backups"
}

# ── 9. Monitoring Workload Identity ──────────────────────────────────────────
resource "azurerm_user_assigned_identity" "monitoring" {
  name                = "mi-monitoring-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  location            = var.location
}

resource "azurerm_federated_identity_credential" "monitoring" {
  name                = "fic-monitoring-${var.environment}"
  resource_group_name = split("/", var.resource_group_id)[4]
  parent_id           = azurerm_user_assigned_identity.monitoring.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:monitoring:kube-prometheus-stack-prometheus"
}

resource "azurerm_role_assignment" "monitoring_reader" {
  scope                = var.resource_group_id
  role_definition_name = "Monitoring Reader"
  principal_id         = azurerm_user_assigned_identity.monitoring.principal_id
  description          = "Prometheus scrapes Azure Monitor metrics via Azure Monitor Data Reader"
}

# ── 10. AKS identity → Private DNS Zone Contributor ──────────────────────────
# Required for private cluster to register its API server in private DNS
resource "azurerm_role_assignment" "aks_private_dns" {
  scope                = "/subscriptions/${var.subscription_id}/resourceGroups/${split("/", var.resource_group_id)[4]}/providers/Microsoft.Network/privateDnsZones/privatelink.${var.location}.azmk8s.io"
  role_definition_name = "Private DNS Zone Contributor"
  principal_id         = var.aks_identity_object_id
  description          = "AKS manages its own private DNS zone for API server FQDN"
}
