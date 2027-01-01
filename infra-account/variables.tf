variable "db_base_name" {
  description = "Domaine métier, par exemple FINANCE."
  type        = string

  validation {
    condition     = can(regex("^[A-Z][A-Z0-9_]*$", var.db_base_name))
    error_message = "db_base_name : majuscules, chiffres et _ uniquement, en commençant par une lettre."
  }
}

variable "environments" {
  description = "Budget mensuel (en crédits) et réglages du warehouse de chaque environnement."
  type = map(object({
    monthly_credits = number
    warehouse_size  = optional(string, "XSMALL")
    auto_suspend    = optional(number, 60) # secondes d'inactivité avant l'arrêt
  }))

  # Un warehouse XSMALL consomme environ 1 crédit par heure de marche.
  default = {
    DEV = { monthly_credits = 10 }
    PPD = { monthly_credits = 5 }
    PRD = { monthly_credits = 5 }
  }

  validation {
    condition     = alltrue([for e in keys(var.environments) : contains(["DEV", "PPD", "PRD"], e)])
    error_message = "Les environnements autorisés sont DEV, PPD et PRD."
  }

  validation {
    condition     = alltrue([for e in values(var.environments) : e.monthly_credits >= 1])
    error_message = "monthly_credits doit valoir au moins 1."
  }
}
