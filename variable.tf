variable "token" {
  type        = string
  description = "terraform.tfvars.example"
}

variable "cloud_id" {
  type = string
}

variable "folder_id" {
  type = string
}

variable "zone" {
  type    = string
  default = "ru-central1-d"
}

variable "image_id" {
  type        = string
  description = "fd806c8slu9j1pa87msc"
}

variable "ssh_public_key" {
  type        = string
  description = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINPu vi@ComputerVi"
}
