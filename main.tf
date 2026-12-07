resource "azurerm_resource_group" "this" {
  name     = "rg-${var.project}-${var.environment}-001"
  location = var.location
  tags     = local.tags
}

module "storage_account" {
  source = "./modules/storage_account"

  # Must be globally unique. [TO CONFIRM] naming convention.
  name                     = "st${var.project}${var.environment}001"
  resource_group_name      = azurerm_resource_group.this.name
  location                 = azurerm_resource_group.this.location
  account_replication_type = var.storage_replication_type
  tags                     = local.tags
}
