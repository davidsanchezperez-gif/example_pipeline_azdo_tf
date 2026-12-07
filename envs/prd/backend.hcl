# [TO CONFIRM] State storage for prd (must already exist; no secrets here, access is via Entra ID/OIDC).
resource_group_name  = "rg-tfstate-prd"
storage_account_name = "sttfstateprd001"
container_name       = "tfstate"
key                  = "example.prd.tfstate"
use_azuread_auth     = true
use_oidc             = true
