#!/bin/bash
# PiVPN: list imported XRay VLESS nodes

### Constants
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=scripts/xray/common.sh
source "${scriptDir}/common.sh"
checkSetupVars
checkDependencies

### Script
printf "\e[1m::: VLESS Nodes Summary :::\e[0m\n"
runXrayHelper list
