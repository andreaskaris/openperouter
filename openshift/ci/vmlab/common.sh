#!/usr/bin/env bash

print_usage() {
  echo "Usage: sudo ${0} <appliance.iso> <config-image.iso>" >&2
}

print_step() {
  echo "============================================="
  echo "${1}"
  echo "============================================="
}

print_success() {
  local BOLD_GREEN
  local COLOR_OFF
  BOLD_GREEN=""
  COLOR_OFF=""
  if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    BOLD_GREEN='\033[1;32m'
    COLOR_OFF='\033[0m'
  fi
  echo -e "${BOLD_GREEN}${1}${COLOR_OFF}"
}

print_fatal() {
  local BOLD_RED
  local COLOR_OFF
  BOLD_RED=""
  COLOR_OFF=""
  if [[ -t 2 && -z "${NO_COLOR:-}" ]]; then
    BOLD_RED='\033[1;31m'
    COLOR_OFF='\033[0m'
  fi
  echo -e "${0##*/}: ${BOLD_RED}${1}${COLOR_OFF}" >&2
  exit 1
}

print_interfaces() {
  echo "  VM interface:"
  echo "    Bridge: ${VM_BRIDGE}"

  echo "  Host interface:"
  echo "    Bridge: ${HOST_BRIDGE}"
}
