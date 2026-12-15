#!/bin/bash
# PiVPN: Import VLESS subscription / vless:// link into XRay

### Constants
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=scripts/xray/common.sh
source "${scriptDir}/common.sh"
checkSetupVars
checkDependencies

### Functions
helpFunc() {
  echo "::: Import a VLESS subscription URL or vless:// link into XRay"
  echo ":::"
  echo -n "::: Usage: pivpn <-a|add> [--subscription <url>] "
  echo "[--link <vless://...>] [--name <name>] [-h|--help]"
  echo ":::"
  echo "::: Commands:"
  echo ":::  [none]                Interactive mode"
  echo ":::  -s,--subscription     Subscription URL returning vless:// links"
  echo ":::  -l,--link             Single vless:// link"
  echo ":::  -n,--name             Name for a single vless:// link"
  echo ":::  -h,--help             Show this help dialog"
}

fetchSubscription() {
  local url="${1}"
  local outfile="${2}"
  local user_agent
  local -a user_agents=(
    "v2rayNG/1.8.5"
    "ClashForWindows/0.20.39"
    "curl/8.0"
  )

  for user_agent in "${user_agents[@]}"; do
    if curl \
      -fsSL \
      --compressed \
      --connect-timeout 10 \
      --max-time 30 \
      --retry 2 \
      --retry-delay 1 \
      -A "${user_agent}" \
      -o "${outfile}" \
      "${url}" 2> /dev/null \
      && [[ -s "${outfile}" ]]; then
      return 0
    fi
  done

  return 1
}

### Script
if [[ "${EUID}" -ne 0 ]]; then
  err "::: Please run this script as root (or via sudo)."
  exit 1
fi

ORIGIN=""
NAME=""

while [[ "$#" -gt 0 ]]; do
  _key="${1}"

  case "${_key}" in
    -s | --subscription | --subscription=*)
      _val="${_key##--subscription=}"
      if [[ "${_val}" == "${_key}" ]]; then
        [[ "$#" -lt 2 ]] \
          && err "::: Missing value for the optional argument '${_key}'." \
          && exit 1
        _val="${2}"
        shift
      fi
      if [[ -n "${ORIGIN}" ]]; then
        err "::: Only one subscription or link can be imported at a time."
        exit 1
      fi
      ORIGIN="${_val}"
      ;;
    -l | --link | --link=*)
      _val="${_key##--link=}"
      if [[ "${_val}" == "${_key}" ]]; then
        [[ "$#" -lt 2 ]] \
          && err "::: Missing value for the optional argument '${_key}'." \
          && exit 1
        _val="${2}"
        shift
      fi
      if [[ -n "${ORIGIN}" ]]; then
        err "::: Only one subscription or link can be imported at a time."
        exit 1
      fi
      ORIGIN="${_val}"
      ;;
    -n | --name | --name=*)
      _val="${_key##--name=}"
      if [[ "${_val}" == "${_key}" ]]; then
        [[ "$#" -lt 2 ]] \
          && err "::: Missing value for the optional argument '${_key}'." \
          && exit 1
        _val="${2}"
        shift
      fi
      NAME="${_val}"
      ;;
    -h | --help)
      helpFunc
      exit 0
      ;;
    *)
      err "::: Error: Got an unexpected argument '${1}'"
      helpFunc
      exit 1
      ;;
  esac

  shift
done

if [[ -z "${ORIGIN}" ]]; then
  read -r -p "Enter a VLESS subscription URL or vless:// link: " ORIGIN
fi

if [[ -z "${ORIGIN}" ]]; then
  err "::: Subscription URL / link cannot be empty."
  exit 1
fi

TMPFILE=""
HELPER_ARGS=()
trap 'if [[ -n "${TMPFILE}" ]]; then rm -f "${TMPFILE}"; fi' EXIT

if [[ "${ORIGIN}" == vless://* ]]; then
  HELPER_ARGS=(import --origin "${ORIGIN}")
elif [[ "${ORIGIN}" == http://* ]] || [[ "${ORIGIN}" == https://* ]]; then
  TMPFILE="$(mktemp)" || {
    err "::: Unable to create temporary file."
    exit 1
  }

  if ! fetchSubscription "${ORIGIN}" "${TMPFILE}"; then
    err "::: Failed to download subscription from ${ORIGIN}"
    err "::: Check the URL/network, or paste a vless:// link manually with --link."
    exit 1
  fi

  HELPER_ARGS=(import --origin "${ORIGIN}" --content-file "${TMPFILE}")
else
  err "::: Expected an http(s) subscription URL or a vless:// link."
  exit 1
fi

if [[ -n "${NAME}" ]]; then
  HELPER_ARGS+=(--name "${NAME}")
fi

if ! xrayApplyHelper "${HELPER_ARGS[@]}"; then
  exit 1
fi

echo "::: XRay configuration updated."
