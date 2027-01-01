# Seule configuration qui utilise ACCOUNTADMIN : Snowflake l'exige pour les
# budgets. Elle se lance à la main, jamais depuis un pipeline.
# Utilisateur, clé et passphrase viennent de scripts/tf-admin-env.sh.
provider "snowflake" {
  organization_name = "MON_ORGANISATION"
  account_name      = "MON_COMPTE"
  role              = "ACCOUNTADMIN"
  authenticator     = "SNOWFLAKE_JWT"
}
