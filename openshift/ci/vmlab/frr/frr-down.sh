#!/usr/bin/env bash

set -euo pipefail

VM_BRIDGE="${VM_BRIDGE:-opelabu-br}"
HOST_BRIDGE="${HOST_BRIDGE:-opelabh-br}"
PODNAME="${POD_NAME:-external}"
FRR_HOST_CONTAINER_NAME="host-frr"

podman pod stop "${PODNAME}" || true
podman pod rm "${PODNAME}" || true

for IFACE in "${HOST_BRIDGE}" "${VM_BRIDGE}"; do
  podman network rm "${IFACE}" || true
done

podman stop "${FRR_HOST_CONTAINER_NAME}" || true
podman rm "${FRR_HOST_CONTAINER_NAME}" || true
