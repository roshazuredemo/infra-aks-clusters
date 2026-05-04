#!/usr/bin/env bash
# tf-apply.sh — Apply saved plan. Always run tf-plan.sh first.
# Usage: ./scripts/tf-apply.sh <environment>
# NOTE: prod-full-stack is blocked — use CloudBees pipeline only.
set -euo pipefail

ENVIRONMENT="${1:-}"
[[ -z "$ENVIRONMENT" ]] && { echo "Usage: $0 <environment>"; exit 1; }

if [[ "$ENVIRONMENT" == "prod-full-stack" ]]; then
  echo "ERROR: prod-full-stack must be applied via CloudBees pipeline only (Principle P4)."
  exit 1
fi

TF_DIR="environments/${ENVIRONMENT}"
[[ ! -f "${TF_DIR}/tfplan" ]] && { echo "ERROR: No plan file found. Run tf-plan.sh first."; exit 1; }

cd "${TF_DIR}"
terraform apply -input=false -auto-approve tfplan

echo ""
echo "Outputs:"
terraform output -json | python3 -c "
import sys, json
for k, v in json.load(sys.stdin).items():
    if not v.get('sensitive', False):
        print(f'  {k}: {v[\"value\"]}')
"
rm -f tfplan
