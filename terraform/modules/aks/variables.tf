variable "resource_group_name"        { type = string }
variable "location"                   { type = string }
variable "environment"                { type = string }
variable "project"                    { type = string }
variable "kubernetes_version"         { type = string }
variable "aks_subnet_id"              { type = string }
variable "pod_subnet_id"              { type = string }
variable "system_node_vm_size"        { type = string }
variable "user_node_vm_size"          { type = string }
variable "user_node_min_count"        { type = number }
variable "user_node_max_count"        { type = number }
variable "user_node_initial_count"    { type = number }
variable "pod_cidr"                   { type = string }
variable "service_cidr"               { type = string }
variable "dns_service_ip"             { type = string }
variable "dns_zone_name"              { type = string }
variable "log_analytics_workspace_id" { type = string }
variable "key_vault_id"               { type = string }
variable "admin_group_object_id"      { type = string; default = "" }
variable "authorized_ip_ranges"       { type = list(string); default = [] }
variable "tags"                       { type = map(string) }
