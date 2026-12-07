output "resource_group_name" {
  description = "Name of the resource group."
  value       = azurerm_resource_group.this.name
}

output "storage_account_name" {
  description = "Name of the deployed storage account."
  value       = module.storage_account.name
}

output "storage_account_id" {
  description = "Resource ID of the deployed storage account."
  value       = module.storage_account.id
}
