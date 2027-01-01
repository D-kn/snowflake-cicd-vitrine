#!/usr/bin/env bash
# Installe Terraform sur l'agent Azure DevOps (inutile sur ton PC).
set -euo pipefail
VERSION="1.17.3"
BASE="https://releases.hashicorp.com/terraform/$VERSION"
ZIP="terraform_${VERSION}_linux_amd64.zip"

cd "$AGENT_TEMPDIRECTORY"
curl -sSfLO --retry 3 "$BASE/$ZIP"
curl -sSfL --retry 3 "$BASE/terraform_${VERSION}_SHA256SUMS" | grep " $ZIP\$" | sha256sum --check -
mkdir -p tfbin && unzip -oq "$ZIP" -d tfbin
echo "##vso[task.prependpath]$AGENT_TEMPDIRECTORY/tfbin"
