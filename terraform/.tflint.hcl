plugin "azurerm" {
  enabled = true
  version = "0.25.1"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}

config {
  module = true
}

rule "azurerm_resource_missing_tags" {
  enabled  = true
  tags     = ["Environment", "ManagedBy"]
  exclude  = []
}

rule "terraform_deprecated_interpolation" { enabled = true }
rule "terraform_unused_declarations"      { enabled = true }
rule "terraform_required_providers"       { enabled = true }
rule "terraform_required_version"         { enabled = true }
rule "terraform_naming_convention"        { enabled = false }
