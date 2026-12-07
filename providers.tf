# Authentication (OIDC) and subscription are provided by the pipeline through
# ARM_CLIENT_ID, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID and ARM_USE_OIDC.
provider "azurerm" {
  features {}

  storage_use_azuread = true
}
