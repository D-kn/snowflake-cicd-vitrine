# Rôles d'accès par schéma : AR_..._RO (lire) et AR_..._RW (remplir et vider).
# Créés seulement là où la politique de locals.tf les demande.

# ---------- Lecture ----------
resource "snowflake_account_role" "read" {
  for_each = toset(local.developer.read_schemas)

  name    = "AR_${local.prefix}_${each.key}_RO"
  comment = "Géré par Terraform (infra) : lecture de ${each.key}"
}

resource "snowflake_grant_privileges_to_account_role" "read_database" {
  for_each = snowflake_account_role.read

  account_role_name = each.value.name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "DATABASE"
    object_name = local.database
  }
}

resource "snowflake_grant_privileges_to_account_role" "read_schema" {
  for_each = snowflake_account_role.read

  account_role_name = each.value.name
  privileges        = ["USAGE"]

  on_schema {
    schema_name = local.schema_fqn[each.key]
  }
}

resource "snowflake_grant_privileges_to_account_role" "read_all" {
  for_each = local.read_objects

  account_role_name = snowflake_account_role.read[each.value.schema].name
  privileges        = ["SELECT"]

  on_schema_object {
    all { # objets déjà présents
      object_type_plural = each.value.type
      in_schema          = local.schema_fqn[each.value.schema]
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "read_future" {
  for_each = local.read_objects

  account_role_name = snowflake_account_role.read[each.value.schema].name
  privileges        = ["SELECT"]

  on_schema_object {
    future { # objets créés plus tard
      object_type_plural = each.value.type
      in_schema          = local.schema_fqn[each.value.schema]
    }
  }
}

# ---------- Écriture des données, sans DDL ----------
resource "snowflake_account_role" "write" {
  for_each = toset(local.developer.write_schemas)

  name    = "AR_${local.prefix}_${each.key}_RW"
  comment = "Géré par Terraform (infra) : données de ${each.key}, sans DDL"
}

resource "snowflake_grant_privileges_to_account_role" "write_all" {
  for_each = snowflake_account_role.write

  account_role_name = each.value.name
  privileges        = local.developer.write_privileges

  on_schema_object {
    all {
      object_type_plural = "TABLES"
      in_schema          = local.schema_fqn[each.key]
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "write_future" {
  for_each = snowflake_account_role.write

  account_role_name = each.value.name
  privileges        = local.developer.write_privileges

  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_schema          = local.schema_fqn[each.key]
    }
  }
}
