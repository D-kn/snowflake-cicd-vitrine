variable "environment" {
  description = "Environnement cible : DEV, PPD ou PRD."
  type        = string

  validation {
    condition     = contains(["DEV", "PPD", "PRD"], var.environment)
    error_message = "environment doit valoir DEV, PPD ou PRD."
  }
}

variable "db_base_name" {
  description = "Domaine métier, par exemple FINANCE. La base s'appellera DB_<ENV>_<DOMAINE>."
  type        = string

  validation {
    condition     = can(regex("^[A-Z][A-Z0-9_]*$", var.db_base_name))
    error_message = "db_base_name : majuscules, chiffres et _ uniquement, en commençant par une lettre."
  }
}

variable "schemas_csv" {
  description = "Schémas à créer, séparés par des virgules."
  type        = string
  default     = "RAW,CURATED,REFINED,REF,ADM"

  validation {
    condition = alltrue([
      for s in split(",", var.schemas_csv) :
      can(regex("^[A-Z][A-Z0-9_]*$", trimspace(s))) && !contains(["PUBLIC", "INFORMATION_SCHEMA"], trimspace(s))
    ])
    error_message = "schemas_csv : noms en majuscules séparés par des virgules, sans PUBLIC ni INFORMATION_SCHEMA."
  }
}
