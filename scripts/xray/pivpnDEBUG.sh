#!/bin/bash
# PiVPN: XRay debug script

### Constants
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=scripts/xray/common.sh
source "${scriptDir}/common.sh"
checkSetupVars
checkDependencies

### Script
echo -e "::::\t\t\e[4mPiVPN XRay debug\e[0m\t\t ::::"
printf "=============================================\n"
echo -e "::::\t\t\e[4mLatest commit\e[0m\t\t ::::"
echo -n "Branch: "

if [[ -d /usr/local/src/pivpn/.git ]]; then
  git --git-dir /usr/local/src/pivpn/.git rev-parse --abbrev-ref HEAD
  git \
    --git-dir /usr/local/src/pivpn/.git log -n 1 \
    --format='Commit: %H%nAuthor: %an%nDate: %ad%nSummary: %s'
else
  echo "not available"
fi

printf "=============================================\n"
echo -e "::::\t  \e[4mInstallation settings\e[0m    \t ::::"

sed -E 's#^(xraySUBSCRIPTION=).*#\1"REDACTED"#' "${xraySetupVars}"

printf "=============================================\n"
echo -e "::::\t\t\e[4mXRay nodes\e[0m\t\t ::::"
runXrayHelper list

printf "=============================================\n"
echo -e "::::\t\t\e[4mXRay config\e[0m\t\t ::::"

if [[ -f "${xrayConfig}" ]]; then
  # Hide VLESS UUIDs before showing the generated config.
  sed -E \
    's/("id"[[:space:]]*:[[:space:]]*")[^"]+/\1REDACTED/g' \
    "${xrayConfig}"
else
  echo "::: ${xrayConfig} does not exist"
fi

printf "=============================================\n"
echo -e "::::\t\t\e[4mConfig test\e[0m\t\t ::::"

if [[ -x "${xrayBin}" ]]; then
  "${xrayBin}" -test -config "${xrayConfig}" 2>&1 || true
  echo -e "::::\t\t\e[4mXRay version\e[0m\t\t ::::"
  "${xrayBin}" version | head -n 1
else
  echo "::: xray binary not found at ${xrayBin}"
fi

printf "=============================================\n"
echo -e "::::\t\t\e[4mService status\e[0m\t\t ::::"

if command -v systemctl > /dev/null; then
  systemctl status "${xrayService}" --no-pager -l 2>&1 || true
  echo "::: Last 50 journal lines:"
  journalctl -u "${xrayService}" -n 50 --no-pager 2>&1 || true
elif command -v rc-service > /dev/null; then
  rc-service "${xrayService}" status 2>&1 || true
else
  echo "::: service manager not available"
fi

printf "=============================================\n"
echo -e "::::\t\t\e[4mFiles\e[0m\t\t\t ::::"
ls -l /etc/pivpn/xray 2>&1 || true
ls -l /usr/local/etc/xray 2>&1 || true

printf "=============================================\n"
echo -e ":::: Debug complete"
printf "=============================================\n"
