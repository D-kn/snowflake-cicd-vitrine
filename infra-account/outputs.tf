output "budgets" {
  description = "Budget mensuel en crédits, par warehouse."
  value       = { for e, w in snowflake_warehouse.this : w.name => snowflake_resource_monitor.this[e].credit_quota }
}
