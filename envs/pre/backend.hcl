# [TO CONFIRM] State storage for pre (must already exist; no secrets here, access is via Entra ID/OIDC).
resource_group_name  = "rg-tfstate-pre"
storage_account_name = "sttfstatepre001"
container_name       = "tfstate"
key                  = "example.pre.tfstate"
use_azuread_auth     = true
use_oidc             = true
