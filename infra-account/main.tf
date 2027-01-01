# Un budget par environnement
resource "snowflake_resource_monitor" "this" {
  for_each = var.environments

  name         = "RM_${each.key}_${var.db_base_name}"
  credit_quota = each.value.monthly_credits

  notify_triggers           = [50, 80] # prévient
  suspend_trigger           = 90       # arrête après les requêtes en cours
  suspend_immediate_trigger = 100      # coupe tout de suite
}

# Un warehouse par environnement, toujours rattaché à son budget
resource "snowflake_warehouse" "this" {
  for_each = var.environments

  name                         = "WH_${each.key}_${var.db_base_name}"
  comment                      = "Géré par Terraform (infra-account)"
  warehouse_type               = "STANDARD"
  warehouse_size               = each.value.warehouse_size
  generation                   = "1"
  auto_suspend                 = each.value.auto_suspend
  auto_resume                  = "true"
  initially_suspended          = true
  statement_timeout_in_seconds = 3600 # une requête ne dépasse jamais 1 heure
  resource_monitor             = snowflake_resource_monitor.this[each.key].name
}

# Le robot Terraform de chaque environnement peut utiliser SON warehouse et en
# redistribuer l'usage (with_grant_option), mais pas en changer la taille ni le budget.
resource "snowflake_grant_privileges_to_account_role" "terraform_warehouse" {
  for_each = var.environments

  account_role_name = "DEPLOY_TF_${each.key}"
  privileges        = ["USAGE", "OPERATE", "MONITOR"]
  with_grant_option = true

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.this[each.key].name
  }
}
