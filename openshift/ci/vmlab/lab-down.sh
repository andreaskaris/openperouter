#!/usr/bin/env bash
# Usage: ./vmlab/lab-down.sh

set -euo pipefail

if (( EUID != 0 )); then
    echo "Usage: sudo ${0}" >&2
    exit 1
fi

SCRIPTDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPTDIR}"/common.sh

print_step "Defining constants"
CUSTOM_DNSMASQ_CONF="/etc/dnsmasq.lab.conf.d"
CUSTOM_DNSMASQ_PIDFILE="/run/dnsmasq.vmlab.pid"
CUSTOM_DNSMASQ_RESOLVCONF_BACKUP="/etc/resolv.conf.vmlab.back"
CUSTOM_DNSMASQ_DISABLE_NM_FILE="/etc/NetworkManager/conf.d/no-dns-vmlab.conf"

print_step "Determining bash flags"
BASH_FLAGS=()
[[ $- =~ x ]] && BASH_FLAGS=(-x)

print_step "Tearing down libvirt components"
"${BASH}" "${BASH_FLAGS[@]}" "${SCRIPTDIR}/vms/vms-down.sh"

print_step "Tearing down podman components"
"${BASH}" "${BASH_FLAGS[@]}" "${SCRIPTDIR}/frr/frr-down.sh"

print_step "Removing DNS configuration"
if [[ -f "${CUSTOM_DNSMASQ_RESOLVCONF_BACKUP}" ]]; then
  \cp "${CUSTOM_DNSMASQ_RESOLVCONF_BACKUP}" /etc/resolv.conf
  rm -f "${CUSTOM_DNSMASQ_RESOLVCONF_BACKUP}"
fi
if [[ -f "${CUSTOM_DNSMASQ_PIDFILE}" ]]; then
  pkill -F "${CUSTOM_DNSMASQ_PIDFILE}" dnsmasq || true
  rm -f "${CUSTOM_DNSMASQ_PIDFILE}"
fi
if [[ -d "${CUSTOM_DNSMASQ_CONF}" ]]; then
  rm -Rf "${CUSTOM_DNSMASQ_CONF}"
fi
if [[ -f "${CUSTOM_DNSMASQ_DISABLE_NM_FILE}" ]]; then
  rm -f "${CUSTOM_DNSMASQ_DISABLE_NM_FILE}"
  systemctl restart NetworkManager
fi
if [[ -f /etc/NetworkManager/dnsmasq.d/00-vmlab.conf ]]; then
  rm -f /etc/NetworkManager/dnsmasq.d/00-vmlab.conf
  systemctl restart NetworkManager
fi

print_step "Disabling iptables rules from the virtual cluster to reach the outside world"
iptables_rules_down

print_success 'OpenPERouter lab removed.'
