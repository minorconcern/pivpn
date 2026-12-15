#!/bin/bash

### Constants
CHECK_PKG_INSTALLED='dpkg-query -s'
scriptdir="/opt/pivpn"
vpn="xray"

if test -f /etc/alpine-release && which apk > /dev/null; then
  CHECK_PKG_INSTALLED='apk --no-cache info -e'
fi

### Functions
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

addSub() {
  shift
  ${SUDO} "${scriptdir}/${vpn}/makeXRAY.sh" "$@"
  exit "${?}"
}

listClients() {
  ${SUDO} "${scriptdir}/${vpn}/listCONF.sh"
  exit "${?}"
}

listConnected() {
  shift
  ${SUDO} "${scriptdir}/${vpn}/clientSTAT.sh" "$@"
  exit "${?}"
}

debug() {
  echo "::: Generating Debug Output"

  ${SUDO} "${scriptdir}/${vpn}/pivpnDEBUG.sh" | tee /tmp/debug.log
  e="${?}"

  echo "::: "
  echo "::: Debug output completed above."
  echo "::: Copy saved to /tmp/debug.log"
  echo "::: "
  exit "${e}"
}

enableClient() {
  shift
  ${SUDO} "${scriptdir}/${vpn}/enableCONF.sh" "$@"
  exit "${?}"
}

disableClient() {
  shift
  ${SUDO} "${scriptdir}/${vpn}/disableCONF.sh" "$@"
  exit "${?}"
}

removeClient() {
  shift
  ${SUDO} "${scriptdir}/${vpn}/removeCONF.sh" "$@"
  exit "${?}"
}

uninstallServer() {
  ${SUDO} "${scriptdir}/uninstall.sh" "${vpn}"
  exit "${?}"
}

updateScripts() {
  shift
  ${SUDO} "${scriptdir}/update.sh" "$@"
  exit "${?}"
}

backup() {
  ${SUDO} "${scriptdir}/backup.sh" "${vpn}"
  exit "${?}"
}

showHelp() {
  echo "::: Control all XRay/VLESS specific functions!"
  echo ":::"
  echo "::: Usage: pivpn <command> [option]"
  echo ":::"
  echo "::: Commands:"
  echo ":::    -a, add              Import a VLESS subscription URL or link"
  echo ":::    -c, clients          Show XRay service and active node status"
  echo ":::    -d, debug            Start a debugging session if having trouble"
  echo ":::    -l, list             List all imported VLESS nodes"
  echo ":::    -e, enable           Enable and activate a VLESS node"
  echo ":::    -r, remove           Remove an imported VLESS node"
  echo ":::  -off, off              Disable a VLESS node"
  echo ":::   -on, on               Enable and activate a VLESS node"
  echo ":::    -h, help             Show this help dialog"
  echo ":::    -u, uninstall        Uninstall pivpn xray from your system!"
  echo ":::   -up, update           Updates PiVPN Scripts"
  echo ":::   -bk, backup           Backup XRay configs and subscriptions"
  exit 0
}

### Script
# Must be root to use this tool
if [[ "${EUID}" -ne 0 ]]; then
  if ${CHECK_PKG_INSTALLED} sudo &> /dev/null; then
    export SUDO="sudo"
  else
    err "::: Please install sudo or run this as root."
    exit 1
  fi
fi

if [[ "$#" == 0 ]]; then
  showHelp
fi

# Allow "pivpn vless ..." even when this script is the single-protocol entrypoint
if [[ "${1}" == "vless" ]] || [[ "${1}" == "xray" ]]; then
  shift
fi

if [[ "$#" == 0 ]]; then
  showHelp
fi

# Handle redirecting to specific functions based on arguments
case "${1}" in
  "-a" | "add")
    addSub "$@"
    ;;
  "-c" | "clients")
    listConnected "$@"
    ;;
  "-d" | "debug")
    debug
    ;;
  "-l" | "list")
    listClients
    ;;
  "-e" | "-enable" | "enable" | "-on" | "on")
    enableClient "$@"
    ;;
  "-o" | "-off" | "off" | "-disable" | "disable")
    disableClient "$@"
    ;;
  "-r" | "remove")
    removeClient "$@"
    ;;
  "-h" | "help")
    showHelp
    ;;
  "-u" | "uninstall")
    uninstallServer
    ;;
  "-up" | "update")
    updateScripts "$@"
    ;;
  "-bk" | "backup")
    backup
    ;;
  *)
    showHelp
    ;;
esac
