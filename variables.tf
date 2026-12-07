variable "project" {
  description = "Project short name, used in resource names and tags."
  type        = string
}

variable "environment" {
  description = "Environment name (dev, pre or prd)."
  type        = string

  validation {
    condition     = contains(["dev", "pre", "prd"], var.environment)
    error_message = "environment must be one of: dev, pre, prd."
  }
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
}

variable "owner" {
  description = "Owner tag value (team or person responsible)."
  type        = string
}

variable "storage_replication_type" {
  description = "Replication type of the storage account (LRS, GRS, ZRS, RAGRS, GZRS, RAGZRS)."
  type        = string
  default     = "LRS"
}
