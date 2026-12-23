#!/usr/bin/env bash
# clear-vip-arp.sh - periodically delete the API VIP neighbor entry.
#
# The neighbor entry can become stuck (note, not STALE, the entry actually remains REACHABLE but with the
# wrong MAC address mapping) through the following mechanism: The API VIP pivots to another master, and
# keepalived's GARP never makes it to the other nodes via the EVPN tunnels.
# The question is still, why, but once this scenario is triggered, the network cannot auto-heal due to our tunnel
# setup.
# The following explanation is from the perspective of a worker node trying to reach the VIP:
# The worker node tries to reach the VIP every x seconds via the old master's (master-0) MAC address. The TCP
# SYN is encapsulated, sent to master-0 via the EVPN tunnel where it is decapsulated and reencapsulated and sent
# towards the new correct owner of the API VIP (master-1 or master-2).
# The return SYN/ACK packet from master-1 or master-2 (with the correct IP + new MAC combination) is directly
# sent from the new owner of the VIP via EVPN to the worker node. However, only ARP replies update the ARP table,
# the kernel won't learn the new IP/MAC mapping from the SYN/ACK and it will send the ACK for the three way
# handshake again to master-0 due to the old ARP entry in the table. That last ACK is dropped by master-0
# because it never saw the SYN/ACK.
# The ARP entry also never times out (it remains REACHABLE) and never goes to PROBE as the host can be reached
# via this asymmetric path (the SYN/ACK makes it back to the worker), and the curls always happen before the
# entry can go into STALE -> DELAY -> PROBE.
# Therefore, the kernel never replaces the old MAC address in the neighbor table with the correct one that it
# sees in the reply.
# Delete the neighbor entry to avoid this scenario.
# As this can happen after every VIP failover, clear-vip-arp.service must keep running after every VIP
# failover: during install stage 1 it is part of the appliance live ISO ignition (via openperouter-master.bu),
# and on the installed cluster it is delivered by the openperouter master and worker MachineConfigs.

VIP="${VIP:-198.51.100.10}"
INTERVAL=5

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - ${1}"
}

while true; do
    sleep "${INTERVAL}"
    if ! ip neigh | grep -q "${VIP} "; then
        continue
    fi
    ENTRY="$(ip neigh | awk '/'"${VIP}"' / { $NF=""; print $0}')"
    # shellcheck disable=SC2086
    ip neigh del ${ENTRY} || true
    log "deleted neighbor entry: ${ENTRY}"
done
