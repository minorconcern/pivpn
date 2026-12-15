#!/bin/bash
# PiVPN: enable and activate an XRay VLESS node

### Constants
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=scripts/xray/common.sh
source "${scriptDir}/common.sh"
checkSetupVars
checkDependencies

### Functions
helpFunc() {
  echo "::: Enable a VLESS node and make it the active outbound"
  echo ":::"
  echo "::: Usage: pivpn <-on|on|-e|enable> [-h|--help] [<node>]"
  echo ":::"
  echo "::: Commands:"
  echo ":::  [none]               Interactive mode"
  echo ":::  <node>               Node index, tag or name to activate"
  echo ":::  -h,--help            Show this help dialog"
}

### Script
SELECTOR=""

while [[ "$#" -gt 0 ]]; do
  case "${1}" in
    -h | --help)
      helpFunc
      exit 0
      ;;
    *)
      if [[ -z "${SELECTOR}" ]]; then
        SELECTOR="${1}"
      else
        err "::: Only one node can be enabled at a time."
        exit 1
      fi
      ;;
  esac

  shift
done

if [[ -z "${SELECTOR}" ]]; then
  runXrayHelper list
  read -r -p "Please enter the Index/Tag/Name of the node to activate: " SELECTOR
fi

if [[ -z "${SELECTOR}" ]]; then
  err "::: You can not leave this blank!"
  exit 1
fi

if ! xrayApplyHelper enable "${SELECTOR}"; then
  exit 1
fi

echo "::: XRay outbound switched to '${SELECTOR}'"
