variable "environment" {
  description = "Environnement cible : DEV, PPD ou PRD."
  type        = string

  validation {
    condition     = contains(["DEV", "PPD", "PRD"], var.environment)
    error_message = "environment doit valoir DEV, PPD ou PRD."
  }
}

variable "db_base_name" {
  description = "Domaine métier, par exemple FINANCE."
  type        = string

  validation {
    condition     = can(regex("^[A-Z][A-Z0-9_]*$", var.db_base_name))
    error_message = "db_base_name : majuscules, chiffres et _ uniquement, en commençant par une lettre."
  }
}

variable "developers" {
  description = "Utilisateurs humains qui reçoivent le rôle développeur (lecture seule en PRD)."
  type        = set(string)
  default     = ["DEV_USER"]
}
