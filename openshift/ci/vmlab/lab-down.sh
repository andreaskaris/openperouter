#!/usr/bin/env bash
# Usage: sudo ./vmlab/lab-up.sh

set -euo pipefail

if (( EUID != 0 )); then
    echo "Usage: sudo ${0}" >&2
    exit 1
fi

SCRIPTDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPTDIR}"/common.sh

print_step "Tearing down libvirt components"
"${SCRIPTDIR}/vms/vms-down.sh"

print_step "Tearing down podman components"
"${SCRIPTDIR}/frr/frr-down.sh"

print_step "Removing DNS"
DNS_LINE="192.168.110.10 api.sno-lab.example.com"
sed -i "/${DNS_LINE}/d" /etc/hosts

print_success 'OpenPERouter lab removed.'
