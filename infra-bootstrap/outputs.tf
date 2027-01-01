output "database_name" {
  description = "Nom de la base créée."
  value       = snowflake_database.this.name
}

output "schema_names" {
  description = "Schémas créés dans la base."
  value       = sort([for s in snowflake_schema.this : s.name])
}
