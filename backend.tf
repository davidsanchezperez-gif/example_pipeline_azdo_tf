# Partial configuration: each environment supplies its own state storage with
#   terraform init -backend-config=envs/<env>/backend.hcl
terraform {
  backend "azurerm" {}
}
