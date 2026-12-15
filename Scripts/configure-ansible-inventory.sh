#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${ROOT_DIR}/terraform"
ANSIBLE_DIR="${ROOT_DIR}/ansible"

command -v terraform >/dev/null 2>&1 || { echo "terraform is required" >&2; exit 1; }

PUBLIC_IP="$(terraform -chdir="${TF_DIR}" output -raw ec2_public_ip)"
: "${ANSIBLE_PRIVATE_KEY_FILE:?Set ANSIBLE_PRIVATE_KEY_FILE to your EC2 SSH private key path}"

if [[ ! -f "${ANSIBLE_PRIVATE_KEY_FILE}" ]]; then
  echo "SSH private key not found: ${ANSIBLE_PRIVATE_KEY_FILE}" >&2
  exit 1
fi

chmod 600 "${ANSIBLE_PRIVATE_KEY_FILE}"
cat > "${ANSIBLE_DIR}/inventory.ini" <<EOF
[web]
${PUBLIC_IP} ansible_user=ec2-user ansible_ssh_private_key_file=${ANSIBLE_PRIVATE_KEY_FILE}
EOF

echo "Created ${ANSIBLE_DIR}/inventory.ini"
echo "Run: ansible-playbook -i ${ANSIBLE_DIR}/inventory.ini ${ANSIBLE_DIR}/site.yml"
