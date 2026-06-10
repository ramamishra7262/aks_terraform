# ── Resource Group ────────────────────────────────────────────────────────────
output "resource_group_name"     { value = azurerm_resource_group.main.name }
output "resource_group_location" { value = azurerm_resource_group.main.location }

# ── Networking ────────────────────────────────────────────────────────────────
output "vnet_id"        { value = module.networking.vnet_id }
output "vnet_name"      { value = module.networking.vnet_name }
output "aks_subnet_id"  { value = module.networking.aks_subnet_id }
output "pe_subnet_id"   { value = module.networking.pe_subnet_id }

# ── AKS ───────────────────────────────────────────────────────────────────────
output "aks_cluster_name"           { value = module.aks.cluster_name }
output "aks_cluster_id"             { value = module.aks.cluster_id }
output "aks_oidc_issuer_url"        { value = module.aks.oidc_issuer_url }
output "aks_fqdn"                   { value = module.aks.fqdn }
output "aks_private_fqdn"           { value = module.aks.private_fqdn }
output "aks_node_resource_group"    { value = module.aks.node_resource_group }
output "aks_log_analytics_workspace_id" {
  value = module.aks.log_analytics_workspace_id
}

# ── ACR ───────────────────────────────────────────────────────────────────────
output "acr_name"         { value = module.acr.acr_name }
output "acr_login_server" { value = module.acr.acr_login_server }
output "acr_id"           { value = module.acr.acr_id }

# ── Key Vault ─────────────────────────────────────────────────────────────────
output "key_vault_name" { value = module.keyvault.key_vault_name }
output "key_vault_uri"  { value = module.keyvault.key_vault_uri }
output "key_vault_id"   { value = module.keyvault.key_vault_id }

# ── Storage ───────────────────────────────────────────────────────────────────
output "storage_account_name"          { value = module.storage.storage_account_name }
output "storage_account_id"            { value = module.storage.storage_account_id }
output "storage_primary_blob_endpoint" { value = module.storage.storage_primary_blob_endpoint }

# ── Workload Identities ───────────────────────────────────────────────────────
output "external_dns_workload_identity_client_id" {
  value       = module.role_assignments.external_dns_client_id
  description = "Client ID of the ExternalDNS managed identity (inject into Helm values)"
}
output "cert_manager_workload_identity_client_id" {
  value       = module.role_assignments.cert_manager_client_id
  description = "Client ID of the cert-manager managed identity (inject into Helm values)"
}
output "velero_workload_identity_client_id" {
  value       = module.role_assignments.velero_client_id
}
output "monitoring_workload_identity_client_id" {
  value       = module.role_assignments.monitoring_client_id
}
