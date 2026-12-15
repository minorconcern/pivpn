#!/bin/bash
# PiVPN: XRay client / service status

### Constants
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=scripts/xray/common.sh
source "${scriptDir}/common.sh"
checkSetupVars
checkDependencies

### Functions
scriptusage() {
  echo "::: Show XRay service status and active VLESS node"
  echo ":::"
  echo "::: Usage: pivpn <-c|clients> [-h|--help]"
  echo ":::"
  echo "::: Commands:"
  echo ":::  [none]              Show status"
  echo ":::  -h, help            Show this usage dialog"
}

### Script
while [[ "$#" -gt 0 ]]; do
  case "${1}" in
    -h | --help)
      scriptusage
      exit 0
      ;;
    *)
      shift
      ;;
  esac
done

# shellcheck disable=SC1090
source "${xraySetupVars}"

printf "\e[1m::: XRay Service Status :::\e[0m\n"

if command -v systemctl > /dev/null; then
  if systemctl is-active -q "${xrayService}"; then
    echo "Service: active"
  else
    echo "Service: inactive"
  fi
elif command -v rc-service > /dev/null; then
  if rc-service "${xrayService}" status &> /dev/null; then
    echo "Service: active"
  else
    echo "Service: inactive"
  fi
else
  echo "Service: service manager not available"
fi

if [[ -x "${xrayBin}" ]]; then
  echo "Version: $("${xrayBin}" version | head -n 1)"
else
  echo "Version: xray binary not found"
fi

runXrayHelper status

echo "Listen address: ${xrayLISTEN:-127.0.0.1}"
echo "SOCKS5 port: ${xrayPORT:-10808}"
echo "HTTP proxy port: ${xrayHTTPPORT:-10809}"
echo "Transparent TCP port: ${xrayTPROXYPORT:-12345}"
