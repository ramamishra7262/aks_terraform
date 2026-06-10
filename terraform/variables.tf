# ═══════════════════════════════════════════════════════════════════════════════
# Root variables — AKS Platform
# ═══════════════════════════════════════════════════════════════════════════════

# ── Global ────────────────────────────────────────────────────────────────────
variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "eastus"
}

variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging, or prod."
  }
}

variable "project" {
  description = "Short project name used as prefix in all resource names"
  type        = string
  default     = "aksplt"
  validation {
    condition     = length(var.project) <= 8
    error_message = "project must be 8 chars or fewer (storage account name limit)."
  }
}

variable "tags" {
  description = "Common tags applied to every resource"
  type        = map(string)
  default     = {}
}

# ── Networking ────────────────────────────────────────────────────────────────
variable "vnet_address_space" {
  description = "CIDR block for the VNet"
  type        = string
  default     = "10.0.0.0/16"
}

variable "aks_subnet_prefix" {
  description = "CIDR for AKS node subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "pod_subnet_prefix" {
  description = "CIDR for AKS pod subnet (Azure CNI Overlay delegation)"
  type        = string
  default     = "10.0.2.0/24"
}

variable "appgw_subnet_prefix" {
  description = "CIDR for Application Gateway subnet"
  type        = string
  default     = "10.0.3.0/24"
}

variable "pe_subnet_prefix" {
  description = "CIDR for private endpoint subnet (ACR, Key Vault, Storage)"
  type        = string
  default     = "10.0.4.0/24"
}

variable "jumpbox_subnet_prefix" {
  description = "CIDR for jump box / Bastion access subnet"
  type        = string
  default     = "10.0.5.0/27"
}

variable "bastion_subnet_prefix" {
  description = "CIDR for Azure Bastion subnet (must be named AzureBastionSubnet)"
  type        = string
  default     = "10.0.6.0/27"
}

# ── AKS ───────────────────────────────────────────────────────────────────────
variable "kubernetes_version" {
  description = "AKS Kubernetes version"
  type        = string
  default     = "1.28.5"
}

variable "system_node_vm_size" {
  description = "VM size for the system node pool (runs critical add-ons only)"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "user_node_vm_size" {
  description = "VM size for the user node pool (runs workloads)"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "user_node_min_count" {
  description = "Minimum user node count for cluster autoscaler"
  type        = number
  default     = 1
}

variable "user_node_max_count" {
  description = "Maximum user node count for cluster autoscaler"
  type        = number
  default     = 10
}

variable "user_node_initial_count" {
  description = "Initial user node count at creation"
  type        = number
  default     = 2
}

variable "pod_cidr" {
  description = "CIDR for pod IP allocation (Azure CNI Overlay — does NOT need to be part of VNet space)"
  type        = string
  default     = "192.168.0.0/16"
}

variable "service_cidr" {
  description = "CIDR for Kubernetes services (must not overlap VNet or pods)"
  type        = string
  default     = "172.16.0.0/16"
}

variable "dns_service_ip" {
  description = "IP for kube-dns / CoreDNS service (must be within service_cidr)"
  type        = string
  default     = "172.16.0.10"
}

variable "admin_group_object_id" {
  description = "Azure AD group object ID granted AKS cluster admin (optional)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "authorized_ip_ranges" {
  description = "IP ranges authorized to reach the Kubernetes API server (empty = unrestricted within private VNet)"
  type        = list(string)
  default     = []
}

# ── ACR ───────────────────────────────────────────────────────────────────────
variable "acr_sku" {
  description = "ACR SKU (Premium required for private endpoints and geo-replication)"
  type        = string
  default     = "Premium"
  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.acr_sku)
    error_message = "acr_sku must be Basic, Standard, or Premium."
  }
}

# ── Key Vault ─────────────────────────────────────────────────────────────────
variable "kv_soft_delete_retention_days" {
  description = "Number of days Key Vault soft-delete retains deleted vaults/secrets"
  type        = number
  default     = 7
}

# ── Storage ───────────────────────────────────────────────────────────────────
variable "storage_replication_type" {
  description = "Storage account replication type (LRS, ZRS, GRS, GZRS)"
  type        = string
  default     = "ZRS"
}

# ── DNS ───────────────────────────────────────────────────────────────────────
variable "dns_zone_name" {
  description = "Public DNS zone name for ExternalDNS and cert-manager (e.g. dev.example.com)"
  type        = string
}
