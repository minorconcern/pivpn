#!/bin/bash

### Constants
xraySetupVars="/etc/pivpn/xray/setupVars.conf"
xrayHelper="/usr/local/lib/pivpn/xray_config.py"
xrayBin="/usr/local/bin/xray"
xrayConfig="/usr/local/etc/xray/config.json"
xrayNodesFile="/etc/pivpn/xray/nodes.json"
xrayService="xray"

### Functions
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

checkSetupVars() {
  if [[ ! -f "${xraySetupVars}" ]]; then
    err "::: Missing setup vars file!"
    exit 1
  fi
}

checkDependencies() {
  if [[ ! -f "${xrayHelper}" ]]; then
    err "::: Missing XRay helper ${xrayHelper}!"
    exit 1
  fi

  if ! command -v python3 > /dev/null; then
    err "::: python3 is required to manage XRay nodes!"
    exit 1
  fi
}

runXrayHelper() {
  python3 "${xrayHelper}" "$@"
}

xrayBackupState() {
  XRAY_BACKUP_DIR="$(mktemp -d)"
  chmod 700 "${XRAY_BACKUP_DIR}"
  XRAY_HAD_CONFIG=0
  XRAY_HAD_NODES=0

  if [[ -f "${xrayConfig}" ]]; then
    cp -a "${xrayConfig}" "${XRAY_BACKUP_DIR}/config.json"
    XRAY_HAD_CONFIG=1
  fi

  if [[ -f "${xrayNodesFile}" ]]; then
    cp -a "${xrayNodesFile}" "${XRAY_BACKUP_DIR}/nodes.json"
    XRAY_HAD_NODES=1
  fi
}

xrayRestoreState() {
  if [[ -n "${XRAY_BACKUP_DIR:-}" ]] && [[ -d "${XRAY_BACKUP_DIR}" ]]; then
    if [[ "${XRAY_HAD_CONFIG:-0}" -eq 1 ]]; then
      install -m 600 "${XRAY_BACKUP_DIR}/config.json" "${xrayConfig}"
    else
      rm -f "${xrayConfig}"
    fi

    if [[ "${XRAY_HAD_NODES:-0}" -eq 1 ]]; then
      install -m 600 "${XRAY_BACKUP_DIR}/nodes.json" "${xrayNodesFile}"
    else
      rm -f "${xrayNodesFile}"
    fi

    rm -rf "${XRAY_BACKUP_DIR}"
    unset XRAY_BACKUP_DIR XRAY_HAD_CONFIG XRAY_HAD_NODES
  fi
}

xrayCleanupState() {
  if [[ -n "${XRAY_BACKUP_DIR:-}" ]] && [[ -d "${XRAY_BACKUP_DIR}" ]]; then
    rm -rf "${XRAY_BACKUP_DIR}"
  fi
  unset XRAY_BACKUP_DIR XRAY_HAD_CONFIG XRAY_HAD_NODES
}

xrayTestConfig() {
  "${xrayBin}" -test -config "${xrayConfig}"
}

xrayReloadService() {
  if command -v systemctl > /dev/null; then
    if systemctl is-active -q "${xrayService}" &> /dev/null; then
      systemctl restart "${xrayService}"
    else
      systemctl start "${xrayService}"
    fi
  elif command -v rc-service > /dev/null; then
    if rc-service "${xrayService}" status &> /dev/null; then
      rc-service "${xrayService}" restart
    else
      rc-service "${xrayService}" start
    fi
  else
    return 1
  fi
}

# Apply a helper mutation with a backup, config validation and service reload.
xrayApplyHelper() {
  xrayBackupState

  if ! runXrayHelper "$@"; then
    xrayRestoreState
    return 1
  fi

  if ! xrayTestConfig > /dev/null 2>&1; then
    err "::: XRay configuration test failed; rolling back."
    xrayTestConfig >&2 || true
    xrayRestoreState
    return 1
  fi

  if command -v systemctl > /dev/null \
    || command -v rc-service > /dev/null; then
    if ! xrayReloadService; then
      err "::: Failed to reload/restart the xray service; rolling back."
      xrayRestoreState
      xrayReloadService > /dev/null 2>&1 || true
      return 1
    fi
  fi

  xrayCleanupState
  return 0
}
