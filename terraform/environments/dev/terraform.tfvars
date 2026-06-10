environment             = "dev"
location                = "eastus"
project                 = "aksplt"

vnet_address_space      = "10.0.0.0/16"
aks_subnet_prefix       = "10.0.1.0/24"
pod_subnet_prefix       = "10.0.2.0/24"
appgw_subnet_prefix     = "10.0.3.0/24"
pe_subnet_prefix        = "10.0.4.0/24"
jumpbox_subnet_prefix   = "10.0.5.0/27"
bastion_subnet_prefix   = "10.0.6.0/27"

kubernetes_version      = "1.28.5"
system_node_vm_size     = "Standard_D2s_v3"
user_node_vm_size       = "Standard_D4s_v3"
user_node_min_count     = 1
user_node_max_count     = 4
user_node_initial_count = 1

pod_cidr       = "192.168.0.0/16"
service_cidr   = "172.16.0.0/16"
dns_service_ip = "172.16.0.10"

acr_sku                      = "Premium"
kv_soft_delete_retention_days = 7
storage_replication_type     = "LRS"

dns_zone_name = "dev.example.com"

tags = {
  CostCenter = "dev-team"
  Owner      = "rama-mishra"
}
