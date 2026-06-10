variable "resource_group_name"       { type = string }
variable "location"                  { type = string }
variable "environment"               { type = string }
variable "project"                   { type = string }
variable "tenant_id"                 { type = string }
variable "soft_delete_retention_days" { type = number; default = 7 }
variable "pe_subnet_id"              { type = string }
variable "vnet_id"                   { type = string }
variable "kv_private_dns_zone_id"    { type = string; default = "" }
variable "tags"                      { type = map(string) }
