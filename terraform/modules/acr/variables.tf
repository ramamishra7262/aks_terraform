variable "resource_group_name"      { type = string }
variable "location"                 { type = string }
variable "environment"              { type = string }
variable "project"                  { type = string }
variable "sku"                      { type = string; default = "Premium" }
variable "pe_subnet_id"             { type = string }
variable "vnet_id"                  { type = string }
variable "acr_private_dns_zone_id"  { type = string; default = "" }
variable "tags"                     { type = map(string) }
