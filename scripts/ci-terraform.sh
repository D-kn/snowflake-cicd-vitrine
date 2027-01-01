#!/usr/bin/env bash
# Lance infra/ dans le pipeline, à l'intérieur d'une tâche AzureCLI.
# Usage : bash scripts/ci-terraform.sh plan|apply
set -euo pipefail
MODE="$1"
cd "$(dirname "$0")/../infra"

# Accès au state : identité de la service connection, sans mot de passe
export ARM_USE_OIDC=true ARM_USE_CLI=false
export ARM_CLIENT_ID="$servicePrincipalId" ARM_TENANT_ID="$tenantId" ARM_OIDC_TOKEN="$idToken"

# Accès à Snowflake ; retire les fins de ligne Windows de la clé
SNOWFLAKE_PRIVATE_KEY="$(tr -d '\r' < "$TF_KEY_FILE")"; export SNOWFLAKE_PRIVATE_KEY

KEY="infra/$(printf '%s/%s.tfstate' "$TF_VAR_db_base_name" "$TF_VAR_environment" | tr '[:upper:]' '[:lower:]')"
PLAN="$AGENT_TEMPDIRECTORY/infra.tfplan"
echo "Base : DB_${TF_VAR_environment}_${TF_VAR_db_base_name}, state : $KEY"

terraform init -input=false -lockfile=readonly -backend-config="key=$KEY"
terraform plan -input=false -lock-timeout=5m -out="$PLAN"

# Empreinte du plan : en PRD, on n'applique que le plan qui a été relu.
HASH="$(terraform show -no-color "$PLAN" | sha256sum | cut -d' ' -f1)"
echo "##vso[task.setvariable variable=planHash;isOutput=true]$HASH"

# Au tout premier plan d'un environnement, Liquibase n'a encore aucun droit.
if [ "$MODE" = "apply" ] || [ -n "$(terraform state list 2>/dev/null || true)" ]; then
  echo "##vso[task.setvariable variable=INFRA_READY]true"
fi

if [ "$MODE" = "apply" ]; then
  if [ -n "${EXPECTED_HASH:-}" ] && [ "$EXPECTED_HASH" != "$HASH" ]; then
    echo "##vso[task.logissue type=error]Le plan a changé depuis ta relecture. Relance le pipeline."
    exit 1
  fi
  terraform apply -input=false -lock-timeout=5m "$PLAN"
fi
