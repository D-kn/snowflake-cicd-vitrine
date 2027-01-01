#!/usr/bin/env bash
# Refuse les changelogs Liquibase qui enfreignent les règles du projet.
# Usage : bash scripts/check-changelogs.sh
set -euo pipefail
cd "$(dirname "$0")/../liquibase/changelog"
ERRORS=0

fail() { echo "ERREUR  $1 : $2"; ERRORS=$((ERRORS + 1)); }

# Cherche un motif interdit dans le SQL, commentaires exclus
forbid() { # fichier, motif, message
  if sed 's/--.*$//' "$1" | grep -qiE "$2"; then fail "$1" "$3"; fi
}

while IFS= read -r FILE; do
  head -n 1 "$FILE" | grep -qiE '^--[[:space:]]*liquibase formatted sql' \
    || fail "$FILE" "la première ligne doit être « -- liquibase formatted sql »"

  forbid "$FILE" '\bDB_(DEV|PPD|PRD)_|\bUSE[[:space:]]+(DATABASE|ROLE|WAREHOUSE)\b' \
    "aucun nom de base en dur, aucun USE"
  forbid "$FILE" '^[[:space:]]*(GRANT|REVOKE)\b' "les droits sont gérés par Terraform"
  forbid "$FILE" '\b(CREATE|ALTER|DROP)[[:space:]]+(OR[[:space:]]+REPLACE[[:space:]]+)?(TRANSIENT[[:space:]]+)?(DATABASE|SCHEMA|ROLE|USER|WAREHOUSE|RESOURCE[[:space:]]+MONITOR)\b' \
    "bases, schémas, rôles, utilisateurs et warehouses sont gérés par Terraform"
  forbid "$FILE" '\bDROP[[:space:]]+TABLE\b|\bCREATE[[:space:]]+OR[[:space:]]+REPLACE[[:space:]]+(TRANSIENT[[:space:]]+)?TABLE\b' \
    "destruction d'une table et de ses données"
  forbid "$FILE" '\bPUBLIC\.' "le schéma PUBLIC n'existe pas"

  case "$FILE" in
    ./functions/*|./procedures/*) NEED="runOnChange:true splitStatements:false" ;;
    ./views/*)                    NEED="runOnChange:true" ;;
    *)                            NEED="" ;;
  esac
  for OPTION in $NEED; do
    while IFS= read -r LINE; do
      [[ "$LINE" == *"$OPTION"* ]] || fail "$FILE" "option $OPTION manquante"
    done < <(grep -iE '^--[[:space:]]*changeset ' "$FILE" || true)
  done
done < <(find . -name '*.sql' | sort)

[ "$ERRORS" -eq 0 ] || { echo "$ERRORS règle(s) enfreinte(s)."; exit 1; }
echo "OK : tous les changelogs respectent les règles."
