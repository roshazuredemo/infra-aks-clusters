#!/usr/bin/env bash
# tf-plan.sh — Run Terraform plan for a given environment
# Usage: ./scripts/tf-plan.sh <environment>
set -euo pipefail

ENVIRONMENT="${1:-}"
[[ -z "$ENVIRONMENT" ]] && { echo "Usage: $0 <environment>"; exit 1; }

TF_DIR="environments/${ENVIRONMENT}"
[[ ! -d "$TF_DIR" ]] && { echo "ERROR: ${TF_DIR} not found"; exit 1; }

cd "${TF_DIR}"
terraform plan -input=false -out=tfplan -var-file=terraform.tfvars
echo ""
echo "Plan complete. Human-readable summary:"
terraform show -no-color tfplan
echo ""
echo "To apply: ./scripts/tf-apply.sh ${ENVIRONMENT}"
