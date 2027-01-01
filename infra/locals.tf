# La politique d'accès tient dans ce fichier : c'est ici qu'on la lit et qu'on la change.
locals {
  prefix    = "${var.environment}_${var.db_base_name}" # ex. DEV_FINANCE
  database  = "DB_${local.prefix}"                     # créée par infra-bootstrap
  warehouse = "WH_${local.prefix}"                     # créé par infra-account
  schemas   = toset(["RAW", "CURATED", "REFINED", "REF", "ADM"])

  # Droits des développeurs humains, par environnement
  developer_policy = {
    DEV = {
      enabled          = true
      owns_objects     = true # crée, modifie, supprime, appelle
      read_schemas     = []   # inutile : le propriétaire peut tout lire
      write_schemas    = []
      write_privileges = []
    }
    PPD = {
      enabled          = true
      owns_objects     = false # aucun DDL, aucun CALL
      read_schemas     = ["RAW", "CURATED", "REFINED", "REF", "ADM"]
      write_schemas    = ["RAW", "CURATED", "REFINED", "REF"] # pas ADM : suivi Liquibase
      write_privileges = ["INSERT", "DELETE", "TRUNCATE"]
    }
    PRD = {
      enabled          = true  # lecture seule
      owns_objects     = false # aucun DDL, aucun CALL
      read_schemas     = ["CURATED", "REFINED", "REF"]
      write_schemas    = [] # aucune écriture
      write_privileges = []
    }
  }
  developer = local.developer_policy[var.environment]

  # Ce que le propriétaire technique (Liquibase) peut créer, par schéma
  create_privileges = {
    for s in local.schemas : s => concat(
      ["USAGE", "CREATE TABLE", "CREATE VIEW"],
      s == "ADM" ? ["CREATE FUNCTION", "CREATE PROCEDURE"] : []
    )
  }

  # Couples schéma / type d'objet, ex. "ADM/PROCEDURES"
  owned_objects = merge([
    for s in local.schemas : {
      for t in concat(["TABLES", "VIEWS"], s == "ADM" ? ["FUNCTIONS", "PROCEDURES"] : []) :
      "${s}/${t}" => { schema = s, type = t }
    }
  ]...)

  read_objects = merge([
    for s in local.developer.read_schemas : {
      for t in ["TABLES", "VIEWS"] : "${s}/${t}" => { schema = s, type = t }
    }
  ]...)

  schema_fqn = { for s in local.schemas : s => "\"${local.database}\".\"${s}\"" }
}
