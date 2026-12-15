#!/bin/bash
# PiVPN: disable an XRay VLESS node

### Constants
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=scripts/xray/common.sh
source "${scriptDir}/common.sh"
checkSetupVars
checkDependencies

### Functions
helpFunc() {
  echo "::: Disable a VLESS node"
  echo ":::"
  echo "::: Usage: pivpn <-o|-off|off> [-h|--help] [<node>]"
  echo ":::"
  echo "::: Commands:"
  echo ":::  [none]               Interactive mode"
  echo ":::  <node>               Node index, tag or name to disable"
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
        err "::: Only one node can be disabled at a time."
        exit 1
      fi
      ;;
  esac

  shift
done

if [[ -z "${SELECTOR}" ]]; then
  runXrayHelper list
  read -r -p "Please enter the Index/Tag/Name of the node to disable: " SELECTOR
fi

if [[ -z "${SELECTOR}" ]]; then
  err "::: You can not leave this blank!"
  exit 1
fi

if ! xrayApplyHelper disable "${SELECTOR}"; then
  exit 1
fi

echo "::: XRay node '${SELECTOR}' disabled"
