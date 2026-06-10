# ── SSH key for node pools ────────────────────────────────────────────────────
resource "tls_private_key" "ssh" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Store SSH private key in Key Vault
resource "azurerm_key_vault_secret" "ssh_private_key" {
  name         = "aks-node-ssh-private-key"
  value        = tls_private_key.ssh.private_key_pem
  key_vault_id = var.key_vault_id
  content_type = "application/x-pem-file"
}

# ── Log Analytics Workspace (for Container Insights) ─────────────────────────
resource "azurerm_log_analytics_workspace" "aks" {
  name                = "law-aks-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.environment == "prod" ? 90 : 30
  tags                = var.tags
}

# ── Private AKS Cluster ───────────────────────────────────────────────────────
resource "azurerm_kubernetes_cluster" "main" {
  name                = "aks-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix_private_cluster = "${var.project}-${var.environment}"
  kubernetes_version  = var.kubernetes_version
  node_resource_group = "rg-${var.project}-${var.environment}-nodes"
  sku_tier            = var.environment == "prod" ? "Standard" : "Free"

  # ── PRIVATE CLUSTER ──────────────────────────────────────────────────────
  private_cluster_enabled             = true
  private_dns_zone_id                 = "System"   # AKS manages the private DNS zone
  private_cluster_public_fqdn_enabled = false

  # ── Azure CNI Overlay Networking ─────────────────────────────────────────
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"     # Azure CNI Overlay
    network_policy      = "azure"
    pod_cidr            = var.pod_cidr
    service_cidr        = var.service_cidr
    dns_service_ip      = var.dns_service_ip
    load_balancer_sku   = "standard"
    outbound_type       = "loadBalancer"
    ip_versions         = ["IPv4"]
  }

  # ── System node pool (CriticalAddonsOnly) ────────────────────────────────
  default_node_pool {
    name                        = "system"
    node_count                  = 1
    vm_size                     = var.system_node_vm_size
    vnet_subnet_id              = var.aks_subnet_id
    pod_subnet_id               = var.pod_subnet_id
    type                        = "VirtualMachineScaleSets"
    zones                       = ["1", "2", "3"]
    only_critical_addons_enabled = true
    os_disk_size_gb             = 30
    os_disk_type                = "Ephemeral"
    max_pods                    = 110
    enable_auto_scaling         = false

    upgrade_settings {
      max_surge = "33%"
    }

    node_labels = {
      "nodepool-type" = "system"
      "environment"   = var.environment
    }
  }

  # ── Identity ─────────────────────────────────────────────────────────────
  identity {
    type = "SystemAssigned"
  }

  # ── Workload Identity + OIDC ──────────────────────────────────────────────
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # ── Key Vault Secrets Provider ────────────────────────────────────────────
  key_vault_secrets_provider {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }

  # ── AAD + RBAC ────────────────────────────────────────────────────────────
  azure_active_directory_role_based_access_control {
    managed            = true
    azure_rbac_enabled = true
    admin_group_object_ids = compact([var.admin_group_object_id])
  }

  # ── Container Insights ────────────────────────────────────────────────────
  oms_agent {
    log_analytics_workspace_id      = azurerm_log_analytics_workspace.aks.id
    msi_auth_for_monitoring_enabled = true
  }

  # ── Defender ─────────────────────────────────────────────────────────────
  microsoft_defender {
    log_analytics_workspace_id = azurerm_log_analytics_workspace.aks.id
  }

  # ── Maintenance Window ────────────────────────────────────────────────────
  maintenance_window {
    allowed {
      day   = "Sunday"
      hours = [2, 3, 4]
    }
  }

  # ── Auto-upgrade ─────────────────────────────────────────────────────────
  automatic_channel_upgrade = "patch"

  # ── Node OS upgrade ───────────────────────────────────────────────────────
  node_os_channel_upgrade = "NodeImage"

  # ── Storage profile (for CSI drivers) ────────────────────────────────────
  storage_profile {
    blob_driver_enabled         = true
    disk_driver_enabled         = true
    file_driver_enabled         = true
    snapshot_controller_enabled = true
  }

  linux_profile {
    admin_username = "azureaksadmin"
    ssh_key {
      key_data = tls_private_key.ssh.public_key_openssh
    }
  }

  tags = var.tags

  lifecycle {
    ignore_changes = [
      default_node_pool[0].node_count,
      kubernetes_version,
    ]
  }
}

# ── User Node Pool ────────────────────────────────────────────────────────────
resource "azurerm_kubernetes_cluster_node_pool" "user" {
  name                  = "userpool"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  vm_size               = var.user_node_vm_size
  vnet_subnet_id        = var.aks_subnet_id
  pod_subnet_id         = var.pod_subnet_id
  zones                 = ["1", "2", "3"]
  enable_auto_scaling   = true
  min_count             = var.user_node_min_count
  max_count             = var.user_node_max_count
  node_count            = var.user_node_initial_count
  os_disk_size_gb       = 50
  os_disk_type          = "Managed"
  max_pods              = 110
  mode                  = "User"

  node_labels = {
    "nodepool-type" = "user"
    "environment"   = var.environment
  }

  node_taints = []

  upgrade_settings {
    max_surge = "33%"
  }

  tags = var.tags

  lifecycle {
    ignore_changes = [node_count]
  }
}

# ── Diagnostic Settings → Log Analytics ──────────────────────────────────────
resource "azurerm_monitor_diagnostic_setting" "aks" {
  name                       = "diag-aks-${var.environment}"
  target_resource_id         = azurerm_kubernetes_cluster.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.aks.id

  enabled_log { category = "kube-apiserver" }
  enabled_log { category = "kube-audit" }
  enabled_log { category = "kube-audit-admin" }
  enabled_log { category = "kube-controller-manager" }
  enabled_log { category = "kube-scheduler" }
  enabled_log { category = "cluster-autoscaler" }
  enabled_log { category = "guard" }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
