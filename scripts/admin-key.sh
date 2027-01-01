#!/usr/bin/env bash
# Crée une clé d'administration personnelle, valable 1 jour dans Snowflake.
# Usage : bash scripts/admin-key.sh NOM_UTILISATEUR   (SELECT CURRENT_USER();)
set -euo pipefail

LOGIN="${1:-}"
[[ "$LOGIN" =~ ^[A-Za-z0-9_.@-]+$ ]] || { echo "Usage : $0 NOM_UTILISATEUR"; exit 1; }

KEY_DIR="$HOME/.snowflake-keys"
BASE="$KEY_DIR/admin"
KEY_NAME="KP_ADMIN_$(date +%Y%m%d_%H%M)"
mkdir -p "$KEY_DIR"; chmod 700 "$KEY_DIR"; umask 077

read -r -s -p "Passphrase ADMIN (16 caractères min.) : " KEY_PASS; echo
read -r -s -p "Confirme : " KEY_PASS2; echo
[ "$KEY_PASS" = "$KEY_PASS2" ] || { echo "Passphrases différentes."; exit 1; }
[ "${#KEY_PASS}" -ge 16 ] || { echo "Passphrase trop courte."; exit 1; }
export KEY_PASS

openssl genrsa 2048 2>/dev/null \
  | openssl pkcs8 -topk8 -v2 aes-256-cbc -inform PEM -passout env:KEY_PASS -out "$BASE.p8"
openssl rsa -in "$BASE.p8" -passin env:KEY_PASS -pubout -out "$BASE.pub" 2>/dev/null
PUB="$(grep -v 'PUBLIC KEY' "$BASE.pub" | tr -d '\r\n')"
printf '%s' "$LOGIN" > "$BASE.user"

cat > "$KEY_DIR/add_keys_admin.sql" <<SQL
USE ROLE ACCOUNTADMIN;
ALTER USER "$LOGIN" ADD KEY PAIR $KEY_NAME PUBLIC_KEY = '$PUB' DAYS_TO_EXPIRY = 1;
SHOW USER KEY PAIRS FOR USER "$LOGIN";
SQL
echo "OK : clé $KEY_NAME créée, valable 1 jour après son enregistrement."
echo "SQL à exécuter dans Snowsight : $KEY_DIR/add_keys_admin.sql"
