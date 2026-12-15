#!/bin/bash
# PiVPN: remove one or more XRay VLESS nodes

### Constants
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=scripts/xray/common.sh
source "${scriptDir}/common.sh"
checkSetupVars
checkDependencies

### Functions
helpFunc() {
  echo "::: Remove imported VLESS node(s)"
  echo ":::"
  echo -n "::: Usage: pivpn <-r|remove> [-y|--yes] [-h|--help] "
  echo "[<node-1> ... <node-n>]"
  echo ":::"
  echo "::: Commands:"
  echo ":::  [none]               Interactive mode"
  echo ":::  <node>               Node index, tag or name to remove"
  echo ":::  -y,--yes             Remove node(s) without confirmation"
  echo ":::  -h,--help            Show this help dialog"
}

### Script
CONFIRM=false
SELECTORS=()

while [[ "$#" -gt 0 ]]; do
  case "${1}" in
    -h | --help)
      helpFunc
      exit 0
      ;;
    -y | --yes)
      CONFIRM=true
      ;;
    *)
      SELECTORS+=("${1}")
      ;;
  esac

  shift
done

if [[ "${#SELECTORS[@]}" -eq 0 ]]; then
  runXrayHelper list
  read -r -p "Please enter the Index/Tag/Name of node(s) to remove: " -a SELECTORS
fi

if [[ "${#SELECTORS[@]}" -eq 0 ]]; then
  err "::: You can not leave this blank!"
  exit 1
fi

if [[ "${CONFIRM}" != 'true' ]]; then
  read -r -p "Do you really want to remove ${SELECTORS[*]}? [y/N] " REPLY
  if [[ ! "${REPLY}" =~ ^[Yy]$ ]]; then
    err "Aborting operation"
    exit 1
  fi
fi

if ! xrayApplyHelper remove "${SELECTORS[@]}"; then
  exit 1
fi

echo "::: Node(s) removed."
