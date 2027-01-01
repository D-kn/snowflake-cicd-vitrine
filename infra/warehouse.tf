# Droit d'utiliser le warehouse, sans pouvoir en changer la taille ni le budget.
resource "snowflake_account_role" "warehouse_use" {
  name    = "AR_${local.prefix}_WH_USE"
  comment = "Géré par Terraform (infra) : utilise ${local.warehouse}"
}

resource "snowflake_grant_privileges_to_account_role" "warehouse_use" {
  account_role_name = snowflake_account_role.warehouse_use.name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = local.warehouse
  }
}

resource "snowflake_grant_account_role" "warehouse_to_liquibase" {
  role_name        = snowflake_account_role.warehouse_use.name
  parent_role_name = "DEPLOY_LB_${var.environment}"
}
