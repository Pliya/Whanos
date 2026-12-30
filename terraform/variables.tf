# variables.tf
variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "whanos-rg"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "francecentral"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "whanos"
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "vnet_name" {
  description = "Virtual Network name"
  type        = string
  default     = "whanos-vnet"
}

variable "subnet_name" {
  description = "Subnet name"
  type        = string
  default     = "aks-subnet"
}

variable "azurerm_container_registry_name" {
  description = "Subnet name"
  type        = string
  default     = "whanosacr123"
}

variable "vm_size" {
  description = "Size of the AKS nodes"
  type        = string
  default     = "Standard_B2s"
}

variable "jenkins_vm_size" {
  description = "Size of the Jenkins VM"
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "Admin username for VMs"
  type        = string
  default     = "whanosadmin"
}

variable "tenant_id" {
  description = "Azure Tenant ID"
  type        = string
}

variable "object_id" {
  description = "Azure Object ID for current user or service principal"
  type        = string
}
