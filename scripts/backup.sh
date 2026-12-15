#!/bin/bash
# PiVPN: Backup Script

### Constants
# Find the rows and columns. Will default to 80x24 if it can not be detected.
screen_size="$(stty size 2> /dev/null || echo 24 80)"
rows="$(echo "${screen_size}" | awk '{print $1}')"
columns="$(echo "${screen_size}" | awk '{print $2}')"

# Divide by two so the dialogs take up half of the screen, which looks nice.
r=$((rows / 2))
c=$((columns / 2))
# Unless the screen is tiny
r=$((r < 20 ? 20 : r))
c=$((c < 70 ? 70 : c))

backupdir=pivpnbackup
date="$(date +%Y%m%d-%H%M%S)"
setupVarsFile="setupVars.conf"
setupConfigDir="/etc/pivpn"

CHECK_PKG_INSTALLED='dpkg-query -s'

### Functions
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

checkbackupdir() {
  # Disabling shellcheck error $install_home sourced from $setupVars
  # shellcheck disable=SC2154
  mkdir -p "${install_home}/${backupdir}"
}

backup_openvpn() {
  openvpndir=/etc/openvpn
  ovpnsdir="${install_home}/ovpns"
  backupzip="${date}-pivpnovpnbackup.tgz"

  checkbackupdir
  # shellcheck disable=SC2210
  tar czpf "${install_home}/${backupdir}/${backupzip}" "${openvpndir}" \
    "${ovpnsdir}" > /dev/null 2>&1

  echo -e "Backup created in ${install_home}/${backupdir}/${backupzip} "
  echo -e "To restore the backup, follow instructions at:"
  echo -ne "https://docs.pivpn.io/openvpn/"
  echo -e "#migrating-pivpn-openvpn"
}

backup_wireguard() {
  wireguarddir=/etc/wireguard
  configsdir="${install_home}/configs"
  backupzip="${date}-pivpnwgbackup.tgz"

  checkbackupdir
  tar czpf "${install_home}/${backupdir}/${backupzip}" "${wireguarddir}" \
    "${configsdir}" > /dev/null 2>&1

  echo -e "Backup created in ${install_home}/${backupdir}/${backupzip} "
  echo -e "To restore the backup, follow instructions at:"
  echo -ne "https://docs.pivpn.io/wireguard/"
  echo -e "#migrating-pivpn-wireguard"
}

backup_xray() {
  backupzip="${date}-pivpnxraybackup.tgz"
  local -a backupItems=()
  local item

  for item in \
    "${setupConfigDir}/xray" \
    /usr/local/etc/xray \
    /var/log/xray; do
    if [[ -e "${item}" ]]; then
      backupItems+=("${item}")
    fi
  done

  checkbackupdir
  tar czpf "${install_home}/${backupdir}/${backupzip}" \
    "${backupItems[@]}" > /dev/null 2>&1

  echo -e "Backup created in ${install_home}/${backupdir}/${backupzip} "
  echo "::: Restore /etc/pivpn/xray and /usr/local/etc/xray, then run:"
  echo ":::   python3 /usr/local/lib/pivpn/xray_config.py regenerate"
  echo ":::   systemctl restart xray"
}

### Script
installedVPNs=()
for candidate in wireguard openvpn xray; do
  if [[ -r "${setupConfigDir}/${candidate}/${setupVarsFile}" ]]; then
    installedVPNs+=("${candidate}")
  fi
done

if [[ "${#installedVPNs[@]}" -eq 0 ]]; then
  err "::: Missing setup vars file!"
  exit 1
fi

if [[ "$#" -ge 1 ]]; then
  VPN="${1,,}"
  if [[ " ${installedVPNs[*]} " != *" ${VPN} "* ]]; then
    err "::: VPN ${1} is not installed"
    exit 1
  fi
  echo "::: Backing up VPN: ${VPN}"
elif [[ "${#installedVPNs[@]}" -gt 1 ]]; then
  VPNChooseOptions=()
  firstInstalledVPN=1

  for candidate in "${installedVPNs[@]}"; do
    case "${candidate}" in
      wireguard)
        vpnLabel="WireGuard"
        ;;
      openvpn)
        vpnLabel="OpenVPN"
        ;;
      xray)
        vpnLabel="XRay"
        ;;
    esac

    if [[ "${firstInstalledVPN}" -eq 1 ]]; then
      vpnState="on"
      firstInstalledVPN=0
    else
      vpnState="off"
    fi

    VPNChooseOptions+=("${vpnLabel}" "" "${vpnState}")
  done

  chooseVPNCmd=(whiptail
    --backtitle "Setup PiVPN"
    --title "Backup"
    --separate-output
    --radiolist "Multiple VPNs are installed, choose a VPN to backup \
(press space to select):"
    "${r}" "${c}" "${#installedVPNs[@]}")

  if VPN="$("${chooseVPNCmd[@]}" "${VPNChooseOptions[@]}" 2>&1 \
    > /dev/tty)"; then
    echo "::: Backing up VPN: ${VPN}"
    VPN="${VPN,,}"
  else
    err "::: Cancel selected, exiting...."
    exit 1
  fi
else
  VPN="${installedVPNs[0]}"
fi

setupVars="${setupConfigDir}/${VPN}/${setupVarsFile}"

if [[ ! -f "${setupVars}" ]]; then
  err "::: Missing setup vars file!"
  exit 1
fi

# shellcheck disable=SC1090
source "${setupVars}"

if [[ "${PLAT}" == 'Alpine' ]]; then
  CHECK_PKG_INSTALLED='apk --no-cache info -e'
fi

if [[ "${EUID}" -ne 0 ]]; then
  if ${CHECK_PKG_INSTALLED} sudo &> /dev/null; then
    export SUDO="sudo"
  else
    err "::: Please install sudo or run this as root."
    exit 1
  fi
fi

if [[ "${VPN}" == "wireguard" ]]; then
  backup_wireguard
elif [[ "${VPN}" == "xray" ]]; then
  backup_xray
else
  backup_openvpn
fi
