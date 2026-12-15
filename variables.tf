variable "azure_region" {
  description = "Region de Azure en la que se crean los recursos."
  type        = string
  default     = "eastus"
}

variable "tamano_vm" {
  description = "Tamano de la maquina virtual Linux."
  type        = string
  default     = "Standard_B1s"
}
