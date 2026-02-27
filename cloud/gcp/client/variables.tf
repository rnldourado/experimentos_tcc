variable "project_id" {
  description = "The ID of the project in which to provision resources."
  type        = string
}

variable "region" {
  description = "The region to provision resources."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "The zone to provision resources."
  type        = string
  default     = "us-central1-a"
}

variable "machine_type" {
  description = "The type of machine to use for the VM."
  type        = string
  default     = "e2-medium"
}
