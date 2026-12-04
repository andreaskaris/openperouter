#!/usr/bin/env bash

set -euo pipefail

DNS_CONF="/etc/dnsmasq.conf"

cat <<DNSEOF > "${DNS_CONF}"
address=/api.${CLUSTER_DOMAIN}/${API_VIP}
address=/api-int.${CLUSTER_DOMAIN}/${API_VIP}
address=/.apps.${CLUSTER_DOMAIN}/${INGRESS_VIP}
DNSEOF

echo "  DNS config: api.${CLUSTER_DOMAIN} -> ${API_VIP}"
echo "  DNS config: *.apps.${CLUSTER_DOMAIN} -> ${INGRESS_VIP}"

dnsmasq -d \
  --conf-file="${DNS_CONF}" \
  --no-dhcp-interface="lo" \
  --listen-address="${LISTEN_ADDRESS_IPV4}" \
  --bind-interfaces \
  --no-resolv \
  --no-hosts
