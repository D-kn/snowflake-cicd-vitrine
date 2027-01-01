output "developer_role" {
  description = "Rôle à utiliser par les développeurs, ou message en PRD."
  value       = local.developer.enabled ? snowflake_account_role.developer[0].name : "aucun accès humain"
}

output "developer_access" {
  description = "Rôles d'accès contenus dans le rôle développeur."
  value       = sort(values(local.developer_access_roles))
}
