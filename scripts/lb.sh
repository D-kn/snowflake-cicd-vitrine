#!/usr/bin/env bash
# Lance Liquibase sur DB_<ENV>_<DOMAINE> avec le compte de service SVC_LB_<ENV>.
# Usage : bash scripts/lb.sh DEV FINANCE status|validate|update-sql|update [options]
# PPD et PRD sont réservés au pipeline.
set -euo pipefail

ENV_NAME="${1:-}"; DOMAIN="${2:-}"; [ $# -ge 3 ] || { echo "Usage : $0 DEV DOMAINE COMMANDE"; exit 1; }
shift 2
case "$ENV_NAME" in DEV|PPD|PRD) ;; *) echo "Environnement inconnu : $ENV_NAME"; exit 1 ;; esac
[[ "$DOMAIN" =~ ^[A-Z][A-Z0-9_]*$ ]] || { echo "Domaine en majuscules, par exemple FINANCE."; exit 1; }
if [ "$ENV_NAME" != "DEV" ] && [ "${TF_BUILD:-}" != "True" ]; then
  echo "Refusé : $ENV_NAME se déploie uniquement par azure-pipelines.yml."; exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KEY_FILE="${LB_KEY_FILE:-$HOME/.snowflake-keys/svc_LB_${ENV_NAME}.p8}"
LB_HOME="$HOME/.liquibase/5.0.5"
[ -f "$KEY_FILE" ] || { echo "Clé introuvable : $KEY_FILE"; exit 1; }
[ -f "$LB_HOME/internal/lib/liquibase-core.jar" ] || { echo "Lance d'abord : bash scripts/install-liquibase.sh"; exit 1; }

PASS="${LB_PASSPHRASE:-}"
if [ -z "$PASS" ]; then read -r -s -p "Passphrase ${ENV_NAME} : " PASS; echo; fi
P="$PASS" openssl pkey -in "$KEY_FILE" -passin env:P -noout 2>/dev/null || { echo "Passphrase incorrecte."; exit 1; }

# Sous Windows, Java veut des chemins C:/... et non /c/...
winpath() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

# Les secrets passent par un fichier temporaire privé, jamais par la ligne de commande.
umask 077
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
{
  echo "private_key_file=$(winpath "$KEY_FILE")"
  echo "private_key_file_pwd=${PASS//\\/\\\\}"
} > "$TMP/driver.properties"
cat > "$TMP/liquibase.properties" <<PROPS
liquibase.command.url=jdbc:snowflake://MON_ORGANISATION-MON_COMPTE.snowflakecomputing.com/?db=DB_${ENV_NAME}_${DOMAIN}&schema=ADM&warehouse=WH_${ENV_NAME}_${DOMAIN}&role=DEPLOY_LB_${ENV_NAME}&authenticator=SNOWFLAKE_JWT
liquibase.command.username=SVC_LB_${ENV_NAME}
liquibase.command.changelogFile=changelog/master.yaml
liquibase.command.driverPropertiesFile=$(winpath "$TMP/driver.properties")
liquibase.liquibaseSchemaName=ADM
liquibase.showBanner=false
liquibase.analytics.enabled=false
PROPS

# Ignore un JAVA_HOME qui pointe vers un Java désinstallé
[ -d "${JAVA_HOME:-}" ] || unset JAVA_HOME
export LIQUIBASE_HOME; LIQUIBASE_HOME="$(winpath "$LB_HOME")"
# enableBouncyCastle : lecture des clés chiffrées par le driver JDBC
export JAVA_OPTS="-Dnet.snowflake.jdbc.enableBouncyCastle=true --add-opens=java.base/java.nio=ALL-UNNAMED"

echo "Cible : DB_${ENV_NAME}_${DOMAIN} (compte SVC_LB_${ENV_NAME})"
cd "$ROOT/liquibase" # chemins de changelog identiques sur PC et dans le pipeline
bash "$LB_HOME/liquibase" --defaults-file="$(winpath "$TMP/liquibase.properties")" "$@"
