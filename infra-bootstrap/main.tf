locals {
  database_name = "DB_${var.environment}_${var.db_base_name}"
  schemas       = toset([for s in split(",", var.schemas_csv) : trimspace(s)])
}

resource "snowflake_database" "this" {
  name                           = local.database_name
  comment                        = "Géré par Terraform (infra-bootstrap)"
  drop_public_schema_on_creation = true

  lifecycle {
    prevent_destroy = true # Terraform refusera tout plan qui supprime la base
  }
}

resource "snowflake_schema" "this" {
  for_each = local.schemas

  database            = snowflake_database.this.name
  name                = each.key
  with_managed_access = "true" # seul le propriétaire du schéma distribue les droits
  comment             = "Géré par Terraform (infra-bootstrap)"

  lifecycle {
    prevent_destroy = true
  }
}
