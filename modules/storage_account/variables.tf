variable "name" {
  description = "Storage account name. Globally unique, 3-24 chars, lowercase letters and digits only."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "name must be 3-24 characters, lowercase letters and digits only."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group where the storage account is created."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "account_tier" {
  description = "Storage account tier (Standard or Premium)."
  type        = string
  default     = "Standard"
}

variable "account_replication_type" {
  description = "Replication type (LRS, GRS, ZRS, RAGRS, GZRS, RAGZRS)."
  type        = string
  default     = "LRS"
}

variable "blob_soft_delete_days" {
  description = "Days to retain soft-deleted blobs and containers."
  type        = number
  default     = 7
}

variable "tags" {
  description = "Tags applied to the storage account."
  type        = map(string)
}
