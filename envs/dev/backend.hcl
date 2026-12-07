# [TO CONFIRM] State storage for dev (must already exist; no secrets here, access is via Entra ID/OIDC).
resource_group_name  = "rg-tfstate-dev"
storage_account_name = "sttfstatedev001"
container_name       = "tfstate"
key                  = "example.dev.tfstate"
use_azuread_auth     = true
use_oidc             = true
