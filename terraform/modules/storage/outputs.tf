output "storage_account_id"          { value = azurerm_storage_account.main.id }
output "storage_account_name"        { value = azurerm_storage_account.main.name }
output "storage_primary_blob_endpoint" { value = azurerm_storage_account.main.primary_blob_endpoint }
output "velero_container_name"       { value = azurerm_storage_container.velero.name }
output "log_analytics_workspace_id"  { value = azurerm_log_analytics_workspace.platform.id }
output "storage_identity_id"         { value = azurerm_storage_account.main.identity[0].principal_id }
