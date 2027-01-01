# AR_<ENV>_<DOMAINE>_OWNER : propriétaire technique de tous les objets.
# Il est porté par le robot Liquibase et, en DEV seulement, par les développeurs.
resource "snowflake_account_role" "owner" {
  name    = "AR_${local.prefix}_OWNER"
  comment = "Géré par Terraform (infra) : propriétaire des objets de ${local.database}"
}

# Le propriétaire des schémas (robot Terraform) chapeaute ce rôle.
resource "snowflake_grant_account_role" "owner_to_terraform" {
  role_name        = snowflake_account_role.owner.name
  parent_role_name = "DEPLOY_TF_${var.environment}"
}

resource "snowflake_grant_account_role" "owner_to_liquibase" {
  role_name        = snowflake_account_role.owner.name
  parent_role_name = "DEPLOY_LB_${var.environment}"
}

resource "snowflake_grant_privileges_to_account_role" "owner_database" {
  account_role_name = snowflake_account_role.owner.name
  privileges        = ["USAGE"] # ni MODIFY, ni CREATE SCHEMA

  on_account_object {
    object_type = "DATABASE"
    object_name = local.database
  }
}

resource "snowflake_grant_privileges_to_account_role" "owner_schema" {
  for_each = local.create_privileges

  account_role_name = snowflake_account_role.owner.name
  privileges        = each.value

  on_schema {
    schema_name = local.schema_fqn[each.key]
  }
}

# Tout objet créé, par un humain ou par Liquibase, appartient à ce rôle :
# aucun des deux ne peut bloquer l'autre.
resource "snowflake_grant_ownership" "future_objects" {
  for_each = local.owned_objects

  account_role_name = snowflake_account_role.owner.name

  on {
    future {
      object_type_plural = each.value.type
      in_schema          = local.schema_fqn[each.value.schema]
    }
  }

  depends_on = [
    snowflake_grant_account_role.owner_to_terraform,
    snowflake_grant_privileges_to_account_role.owner_schema,
  ]
}
