#!/usr/bin/env bash
# Usage : bash scripts/gen-keys.sh DEV|PPD|PRD
set -euo pipefail

ENV_NAME="${1:-}"
case "$ENV_NAME" in DEV|PPD|PRD) ;; *) echo "Usage: $0 DEV|PPD|PRD"; exit 1 ;; esac

KEY_DIR="$HOME/.snowflake-keys"
SQL_FILE="$KEY_DIR/add_keys_${ENV_NAME}.sql"
mkdir -p "$KEY_DIR"; chmod 700 "$KEY_DIR"; umask 077

for TOOL in TF LB; do
  if [ -e "$KEY_DIR/svc_${TOOL}_${ENV_NAME}.p8" ]; then
    echo "Une clé existe déjà pour ${TOOL}/${ENV_NAME} : arrêt, rien n'est écrasé."; exit 1
  fi
done

read -r -s -p "Passphrase ${ENV_NAME} (16 caractères min.) : " KEY_PASS; echo
read -r -s -p "Confirme : " KEY_PASS2; echo
[ "$KEY_PASS" = "$KEY_PASS2" ] || { echo "Passphrases différentes."; exit 1; }
[ "${#KEY_PASS}" -ge 16 ] || { echo "Passphrase trop courte."; exit 1; }
export KEY_PASS

echo "USE ROLE USERADMIN;" > "$SQL_FILE"
for TOOL in TF LB; do
  BASE="$KEY_DIR/svc_${TOOL}_${ENV_NAME}"
  openssl genrsa 2048 2>/dev/null \
    | openssl pkcs8 -topk8 -v2 aes-256-cbc -inform PEM -passout env:KEY_PASS -out "$BASE.p8"
  openssl rsa -in "$BASE.p8" -passin env:KEY_PASS -pubout -out "$BASE.pub" 2>/dev/null
  PUB="$(grep -v 'PUBLIC KEY' "$BASE.pub" | tr -d '\r\n')"
  echo "ALTER USER SVC_${TOOL}_${ENV_NAME} ADD KEY PAIR KP_${TOOL}_${ENV_NAME} PUBLIC_KEY = '${PUB}' DAYS_TO_EXPIRY = 90;" >> "$SQL_FILE"
  echo "OK : $BASE.p8 ($(head -n 1 "$BASE.p8"))"
done
echo "SQL à exécuter dans Snowsight : $SQL_FILE"
