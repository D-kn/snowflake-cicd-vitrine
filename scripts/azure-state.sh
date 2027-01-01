#!/usr/bin/env bash
# Crée le stockage Azure du state Terraform. À lancer une fois, relançable sans danger.
# Usage : bash scripts/azure-state.sh
set -euo pipefail

# Empêche Git Bash de transformer "/subscriptions/..." en chemin Windows
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'

LOCATION="${1:-germanywestcentral}"
RG="rg-snowflake-tfstate"
CONTAINER="tfstate"

SUB_ID="$(az account show --query id -o tsv | tr -d '\r')"
SUB_NAME="$(az account show --query name -o tsv | tr -d '\r')"
USER_NAME="$(az account show --query user.name -o tsv | tr -d '\r')"

# Nom unique au monde, toujours identique pour un même abonnement
SA="sttfstate$(printf '%s' "$SUB_ID" | sha256sum | cut -c1-10)"

echo "Compte      : $USER_NAME"
echo "Abonnement  : $SUB_NAME"
echo "Stockage    : $SA ($LOCATION)"
read -r -p "C'est bien ton compte PERSONNEL ? Tape oui pour créer : " ANSWER
[ "$ANSWER" = "oui" ] || { echo "Arrêt, rien n'a été créé."; exit 1; }

echo "1/6 Activation du service de stockage (1 à 2 minutes)"
az provider register --namespace Microsoft.Storage --wait -o none

echo "2/6 Groupe de ressources"
az group show --name "$RG" -o none 2>/dev/null || az group create --name "$RG" --location "$LOCATION" -o none

echo "3/6 Compte de stockage (pas d'accès public, pas de clé partagée)"
az storage account create --name "$SA" --resource-group "$RG" --location "$LOCATION" \
  --sku Standard_LRS --kind StorageV2 --https-only true --min-tls-version TLS1_2 \
  --allow-blob-public-access false --allow-shared-key-access false -o none

echo "4/6 Versions et corbeille de 30 jours"
az storage account blob-service-properties update --account-name "$SA" --resource-group "$RG" \
  --enable-versioning true --enable-delete-retention true --delete-retention-days 30 -o none

echo "5/6 Conteneur $CONTAINER"
az storage container-rm create --storage-account "$SA" --resource-group "$RG" --name "$CONTAINER" -o none

echo "6/6 Droit de lecture et d'écriture pour toi"
USER_ID="$(az ad signed-in-user show --query id -o tsv | tr -d '\r')"
az role assignment create --assignee-object-id "$USER_ID" --assignee-principal-type User \
  --role "Storage Blob Data Contributor" \
  --scope "/subscriptions/$SUB_ID/resourceGroups/$RG/providers/Microsoft.Storage/storageAccounts/$SA" -o none

echo
echo "TERMINÉ. À noter pour Terraform :"
echo "  resource_group_name  = \"$RG\""
echo "  storage_account_name = \"$SA\""
echo "  container_name       = \"$CONTAINER\""
