# Prépare ce terminal pour Terraform. À lancer avec "source", pas avec "bash".
# Usage : source scripts/tf-env.sh DEV FINANCE

_tf_env() {
  local env_name="${1:-}" domain="${2:-}" key pass
  case "$env_name" in DEV|PPD|PRD) ;; *) echo "Usage : source scripts/tf-env.sh DEV|PPD|PRD DOMAINE"; return 1 ;; esac
  [ -n "$domain" ] || { echo "Il manque le domaine, par exemple FINANCE."; return 1; }

  key="$HOME/.snowflake-keys/svc_TF_${env_name}.p8"
  [ -f "$key" ] || { echo "Clé introuvable : $key"; return 1; }

  read -r -s -p "Passphrase ${env_name} : " pass; echo
  if ! P="$pass" openssl pkey -in "$key" -passin env:P -noout 2>/dev/null; then
    echo "Passphrase incorrecte, rien n'a été configuré."; return 1
  fi

  # Empêche Git Bash de prendre le contenu de la clé pour un chemin Windows
  export MSYS2_ENV_CONV_EXCL="SNOWFLAKE_PRIVATE_KEY"
  export SNOWFLAKE_PRIVATE_KEY="$(cat "$key")"
  export SNOWFLAKE_PRIVATE_KEY_PASSPHRASE="$pass"
  export TF_VAR_environment="$env_name"
  export TF_VAR_db_base_name="$domain"
  export TF_STATE_SUFFIX="$(printf '%s/%s.tfstate' "$domain" "$env_name" | tr '[:upper:]' '[:lower:]')"

  # Variables du test "snow", inutiles à Terraform
  unset SNOWFLAKE_ACCOUNT SNOWFLAKE_AUTHENTICATOR PRIVATE_KEY_PASSPHRASE
  echo "Prêt : base DB_${env_name}_${domain}, state .../${TF_STATE_SUFFIX}"
}
_tf_env "$@"
