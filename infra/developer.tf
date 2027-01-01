# FR_<ENV>_<DOMAINE>_DEVELOPER : le rôle donné aux personnes. En PRD, il ne fait que lire.
resource "snowflake_account_role" "developer" {
  count = local.developer.enabled ? 1 : 0

  name    = "FR_${local.prefix}_DEVELOPER"
  comment = "Géré par Terraform (infra) : développeur humain en ${var.environment}"
}

locals {
  # Rôles d'accès réunis dans le rôle développeur
  developer_access_roles = local.developer.enabled ? merge(
    { WH_USE = snowflake_account_role.warehouse_use.name },
    local.developer.owns_objects ? { OWNER = snowflake_account_role.owner.name } : {},
    { for s in local.developer.read_schemas : "${s}_RO" => snowflake_account_role.read[s].name },
    { for s in local.developer.write_schemas : "${s}_RW" => snowflake_account_role.write[s].name },
  ) : {}
}

resource "snowflake_grant_account_role" "access_to_developer" {
  for_each = local.developer_access_roles

  role_name        = each.value
  parent_role_name = snowflake_account_role.developer[0].name
}

resource "snowflake_grant_account_role" "developer_to_user" {
  for_each = local.developer.enabled ? var.developers : toset([])

  role_name = snowflake_account_role.developer[0].name
  user_name = each.key
}
