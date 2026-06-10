output "cluster_id"              { value = azurerm_kubernetes_cluster.main.id }
output "cluster_name"            { value = azurerm_kubernetes_cluster.main.name }
output "fqdn"                    { value = azurerm_kubernetes_cluster.main.fqdn }
output "private_fqdn"            { value = azurerm_kubernetes_cluster.main.private_fqdn }
output "node_resource_group"     { value = azurerm_kubernetes_cluster.main.node_resource_group }
output "oidc_issuer_url"         { value = azurerm_kubernetes_cluster.main.oidc_issuer_url }
output "aks_identity_object_id"  { value = azurerm_kubernetes_cluster.main.identity[0].principal_id }
output "kubelet_identity_object_id" { value = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id }
output "kube_config_raw"         { value = azurerm_kubernetes_cluster.main.kube_config_raw; sensitive = true }
output "log_analytics_workspace_id" { value = azurerm_log_analytics_workspace.aks.id }
