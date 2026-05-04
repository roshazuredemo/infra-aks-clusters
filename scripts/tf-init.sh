#!/usr/bin/env bash
# tf-init.sh — Initialise Terraform for a given environment
# Usage: ./scripts/tf-init.sh <environment>
set -euo pipefail

ENVIRONMENT="${1:-}"
[[ -z "$ENVIRONMENT" ]] && { echo "Usage: $0 <environment>"; exit 1; }

TF_DIR="environments/${ENVIRONMENT}"
[[ ! -d "$TF_DIR" ]] && { echo "ERROR: ${TF_DIR} not found"; exit 1; }

for var in ARM_CLIENT_ID ARM_CLIENT_SECRET ARM_SUBSCRIPTION_ID ARM_TENANT_ID; do
  [[ -z "${!var:-}" ]] && { echo "ERROR: ${var} is not set"; exit 1; }
done

cd "${TF_DIR}"
terraform init -input=false -reconfigure
echo "Init complete for: ${ENVIRONMENT}"
