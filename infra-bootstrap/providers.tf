# La clé privée et sa passphrase ne sont PAS ici : elles viennent des variables
# d'environnement SNOWFLAKE_PRIVATE_KEY et SNOWFLAKE_PRIVATE_KEY_PASSPHRASE.
provider "snowflake" {
  organization_name = "MON_ORGANISATION"
  account_name      = "MON_COMPTE"
  user              = "SVC_TF_${var.environment}"
  role              = "DEPLOY_TF_${var.environment}"
  authenticator     = "SNOWFLAKE_JWT"
}
