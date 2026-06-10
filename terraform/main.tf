# ═══════════════════════════════════════════════════════════════════════════════
# AKS Platform — Root Module
# Private AKS cluster · Azure CNI Overlay · ACR · Key Vault · Storage
# ═══════════════════════════════════════════════════════════════════════════════

data "azurerm_client_config" "current" {}
data "azurerm_subscription"  "current" {}

locals {
  prefix = "${var.project}-${var.environment}"

  common_tags = merge(var.tags, {
    Environment = var.environment
    Project     = var.project
    ManagedBy   = "terraform"
    Owner       = "devops-team"
  })
}

# ── Resource Group ────────────────────────────────────────────────────────────
resource "azurerm_resource_group" "main" {
  name     = "rg-${local.prefix}"
  location = var.location
  tags     = local.common_tags
}

# ── Networking (VNet, subnets, NSGs, private DNS zones, Bastion) ──────────────
module "networking" {
  source = "./modules/networking"

  resource_group_name   = azurerm_resource_group.main.name
  location              = var.location
  environment           = var.environment
  project               = var.project
  vnet_address_space    = var.vnet_address_space
  aks_subnet_prefix     = var.aks_subnet_prefix
  pod_subnet_prefix     = var.pod_subnet_prefix
  appgw_subnet_prefix   = var.appgw_subnet_prefix
  pe_subnet_prefix      = var.pe_subnet_prefix
  jumpbox_subnet_prefix = var.jumpbox_subnet_prefix
  bastion_subnet_prefix = var.bastion_subnet_prefix
  tags                  = local.common_tags
}

# ── Azure Container Registry ──────────────────────────────────────────────────
module "acr" {
  source = "./modules/acr"

  resource_group_name      = azurerm_resource_group.main.name
  location                 = var.location
  environment              = var.environment
  project                  = var.project
  sku                      = var.acr_sku
  pe_subnet_id             = module.networking.pe_subnet_id
  vnet_id                  = module.networking.vnet_id
  acr_private_dns_zone_id  = module.networking.acr_private_dns_zone_id
  tags                     = local.common_tags
}

# ── Key Vault ─────────────────────────────────────────────────────────────────
module "keyvault" {
  source = "./modules/keyvault"

  resource_group_name         = azurerm_resource_group.main.name
  location                    = var.location
  environment                 = var.environment
  project                     = var.project
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  soft_delete_retention_days  = var.kv_soft_delete_retention_days
  pe_subnet_id                = module.networking.pe_subnet_id
  vnet_id                     = module.networking.vnet_id
  kv_private_dns_zone_id      = module.networking.kv_private_dns_zone_id
  tags                        = local.common_tags
}

# ── Storage Account ───────────────────────────────────────────────────────────
module "storage" {
  source = "./modules/storage"

  resource_group_name      = azurerm_resource_group.main.name
  location                 = var.location
  environment              = var.environment
  project                  = var.project
  replication_type         = var.storage_replication_type
  pe_subnet_id             = module.networking.pe_subnet_id
  vnet_id                  = module.networking.vnet_id
  storage_blob_dns_zone_id = module.networking.storage_blob_dns_zone_id
  tags                     = local.common_tags
}

# ── Private AKS Cluster ───────────────────────────────────────────────────────
module "aks" {
  source = "./modules/aks"

  resource_group_name        = azurerm_resource_group.main.name
  location                   = var.location
  environment                = var.environment
  project                    = var.project
  kubernetes_version         = var.kubernetes_version
  aks_subnet_id              = module.networking.aks_subnet_id
  pod_subnet_id              = module.networking.pod_subnet_id
  system_node_vm_size        = var.system_node_vm_size
  user_node_vm_size          = var.user_node_vm_size
  user_node_min_count        = var.user_node_min_count
  user_node_max_count        = var.user_node_max_count
  user_node_initial_count    = var.user_node_initial_count
  pod_cidr                   = var.pod_cidr
  service_cidr               = var.service_cidr
  dns_service_ip             = var.dns_service_ip
  dns_zone_name              = var.dns_zone_name
  log_analytics_workspace_id = module.storage.log_analytics_workspace_id
  key_vault_id               = module.keyvault.key_vault_id
  admin_group_object_id      = var.admin_group_object_id
  authorized_ip_ranges       = var.authorized_ip_ranges
  tags                       = local.common_tags

  depends_on = [module.networking, module.keyvault]
}

# ── Role Assignments ──────────────────────────────────────────────────────────
module "role_assignments" {
  source = "./modules/role-assignments"

  aks_kubelet_identity_object_id = module.aks.kubelet_identity_object_id
  aks_identity_object_id         = module.aks.aks_identity_object_id
  acr_id                         = module.acr.acr_id
  key_vault_id                   = module.keyvault.key_vault_id
  storage_account_id             = module.storage.storage_account_id
  resource_group_id              = azurerm_resource_group.main.id
  vnet_id                        = module.networking.vnet_id
  dns_zone_name                  = var.dns_zone_name
  dns_zone_resource_group_name   = azurerm_resource_group.main.name
  subscription_id                = data.azurerm_subscription.current.id
  aks_oidc_issuer_url            = module.aks.oidc_issuer_url
  environment                    = var.environment
  project                        = var.project
  location                       = var.location

  depends_on = [module.aks]
}
