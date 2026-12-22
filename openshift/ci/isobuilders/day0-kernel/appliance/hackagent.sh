#!/usr/bin/env bash

set -euo pipefail

SCRIPTDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "${#}" -lt 1 ]; then
    echo "Usage: ${0} <rhcos-iso-path> [output-iso-path]"
    exit 1
fi

ISO_PATH="${1}"
OUTPUT_ISO="${2:-${1}}"
WORK_DIR=$(mktemp -d)
EXTRACTED_IGN="${WORK_DIR}/extracted.ign"
MODIFIED_IGN="${WORK_DIR}/modified.ign"
HACK_SCRIPT_FILE="${SCRIPTDIR}/resources/hackscript.sh"

cleanup() {
    rm -rf "${WORK_DIR}"
}
trap cleanup EXIT

echo "Extracting ignition from ISO: ${ISO_PATH}"

if sudo coreos-installer iso ignition show "${ISO_PATH}" > "${EXTRACTED_IGN}" 2>/dev/null && [ -s "${EXTRACTED_IGN}" ]; then
    echo "Extracted existing ignition configuration"
else
    echo "No existing ignition found. Aborting"
    exit 1
fi

# Base64 encode the script (use printf to avoid trailing newline)
SCRIPT_B64=$(base64 -w0 < "${HACK_SCRIPT_FILE}")

# Systemd unit file
SYSTEMD_UNIT='[Unit]
Description=Ignition Hack Script
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/ignition-hack.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
'

# Merge into existing ignition
echo "Merging script and systemd unit into ignition..."
jq --arg script_b64 "${SCRIPT_B64}" --arg unit "${SYSTEMD_UNIT}" '
    .storage = (.storage // {}) |
    .storage.files = ((.storage.files // []) + [{
        "group": {},
        "overwrite": true,
        "path": "/usr/local/bin/ignition-hack.sh",
        "user": {
          "name": "root"
        },
        "mode": 365,
        "contents": {
            "source": ("data:text/plain;charset=utf-8;base64," + $script_b64),
            "verification": {}
        }
    }]) |
    .systemd = (.systemd // {}) |
    .systemd.units = ((.systemd.units // []) + [{
        "name": "ignition-hack.service",
        "enabled": true,
        "contents": $unit
    }])
' "${EXTRACTED_IGN}" > "${MODIFIED_IGN}"

echo "--- Generated merged ignition ---"

if [ "${OUTPUT_ISO}" != "${ISO_PATH}" ]; then
    echo "Copying ISO to: ${OUTPUT_ISO}"
    cp "${ISO_PATH}" "${OUTPUT_ISO}"
fi

echo "Removing any existing embedded ignition..."
sudo coreos-installer iso ignition remove "${OUTPUT_ISO}" 2>/dev/null || true

echo "Embedding modified ignition into ISO..."
sudo coreos-installer iso ignition embed -i "${MODIFIED_IGN}" "${OUTPUT_ISO}"

# https://access.redhat.com/solutions/6178742
sudo coreos-installer iso kargs modify --append console=ttyS0,115200n8 "${OUTPUT_ISO}"

echo "Done! Modified ISO: ${OUTPUT_ISO}"
