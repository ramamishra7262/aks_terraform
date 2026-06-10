resource "azurerm_container_registry" "main" {
  name                          = "${replace(var.project, "-", "")}${var.environment}acr"
  resource_group_name           = var.resource_group_name
  location                      = var.location
  sku                           = var.sku
  admin_enabled                 = false
  public_network_access_enabled = false   # Private only

  identity {
    type = "SystemAssigned"
  }

  georeplications {
    location                = "westus2"
    zone_redundancy_enabled = true
    tags                    = var.tags
  }

  network_rule_bypass_option = "AzureServices"

  retention_policy {
    days    = 30
    enabled = true
  }

  trust_policy {
    enabled = true
  }

  encryption {
    enabled = false
  }
  tags = var.tags
}

# ── Private Endpoint for ACR ──────────────────────────────────────────────────
resource "azurerm_private_endpoint" "acr" {
  name                = "pe-acr-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.pe_subnet_id

  private_service_connection {
    name                           = "psc-acr-${var.environment}"
    private_connection_resource_id = azurerm_container_registry.main.id
    subresource_names              = ["registry"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "acr-dns-zone-group"
    private_dns_zone_ids = [var.acr_private_dns_zone_id]
  }
  tags = var.tags
}
