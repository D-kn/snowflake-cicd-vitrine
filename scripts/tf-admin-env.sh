# Prépare ce terminal pour infra-account (ACCOUNTADMIN). À lancer avec "source".
# Ferme la fenêtre dès que tu as fini.
# Usage : source scripts/tf-admin-env.sh FINANCE

_tf_admin_env() {
  local domain="${1:-}" base="$HOME/.snowflake-keys/admin" pass
  [ -n "$domain" ] || { echo "Usage : source scripts/tf-admin-env.sh DOMAINE"; return 1; }
  [ -f "$base.p8" ] && [ -f "$base.user" ] || { echo "Lance d'abord : bash scripts/admin-key.sh NOM_UTILISATEUR"; return 1; }

  read -r -s -p "Passphrase ADMIN : " pass; echo
  if ! P="$pass" openssl pkey -in "$base.p8" -passin env:P -noout 2>/dev/null; then
    echo "Passphrase incorrecte, rien n'a été configuré."; return 1
  fi

  export MSYS2_ENV_CONV_EXCL="SNOWFLAKE_PRIVATE_KEY"
  export SNOWFLAKE_USER="$(cat "$base.user")"
  export SNOWFLAKE_PRIVATE_KEY="$(tr -d '\r' < "$base.p8")"
  export SNOWFLAKE_PRIVATE_KEY_PASSPHRASE="$pass"
  export TF_VAR_db_base_name="$domain"
  export TF_STATE_SUFFIX="$(printf '%s.tfstate' "$domain" | tr '[:upper:]' '[:lower:]')"
  unset SNOWFLAKE_ACCOUNT SNOWFLAKE_AUTHENTICATOR PRIVATE_KEY_PASSPHRASE TF_VAR_environment
  echo "Prêt : ACCOUNTADMIN ($SNOWFLAKE_USER), state account/${TF_STATE_SUFFIX}"
}
_tf_admin_env "$@"
