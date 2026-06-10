environment             = "prod"
location                = "eastus"
project                 = "aksplt"

vnet_address_space      = "10.1.0.0/16"
aks_subnet_prefix       = "10.1.1.0/24"
pod_subnet_prefix       = "10.1.2.0/24"
appgw_subnet_prefix     = "10.1.3.0/24"
pe_subnet_prefix        = "10.1.4.0/24"
jumpbox_subnet_prefix   = "10.1.5.0/27"
bastion_subnet_prefix   = "10.1.6.0/27"

kubernetes_version      = "1.28.5"
system_node_vm_size     = "Standard_D2s_v3"
user_node_vm_size       = "Standard_D8s_v3"
user_node_min_count     = 3
user_node_max_count     = 20
user_node_initial_count = 3

pod_cidr       = "192.168.0.0/16"
service_cidr   = "172.16.0.0/16"
dns_service_ip = "172.16.0.10"

acr_sku                      = "Premium"
kv_soft_delete_retention_days = 90
storage_replication_type     = "ZRS"

dns_zone_name = "example.com"

tags = {
  CostCenter = "platform-team"
  Owner      = "rama-mishra"
}
