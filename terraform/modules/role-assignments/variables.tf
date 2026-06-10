variable "aks_kubelet_identity_object_id"  { type = string }
variable "aks_identity_object_id"          { type = string }
variable "acr_id"                          { type = string }
variable "key_vault_id"                    { type = string }
variable "storage_account_id"             { type = string }
variable "resource_group_id"              { type = string }
variable "vnet_id"                         { type = string }
variable "dns_zone_name"                   { type = string }
variable "dns_zone_resource_group_name"    { type = string }
variable "subscription_id"                { type = string }
variable "aks_oidc_issuer_url"            { type = string }
variable "environment"                    { type = string }
variable "project"                        { type = string }
variable "location"                       { type = string; default = "eastus" }
