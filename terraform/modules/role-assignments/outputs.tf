output "external_dns_client_id"  { value = azurerm_user_assigned_identity.external_dns.client_id }
output "external_dns_mi_id"      { value = azurerm_user_assigned_identity.external_dns.id }
output "cert_manager_client_id"  { value = azurerm_user_assigned_identity.cert_manager.client_id }
output "cert_manager_mi_id"      { value = azurerm_user_assigned_identity.cert_manager.id }
output "velero_client_id"        { value = azurerm_user_assigned_identity.velero.client_id }
output "monitoring_client_id"    { value = azurerm_user_assigned_identity.monitoring.client_id }
