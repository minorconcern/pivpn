#!/bin/bash -e

# Tests pivpn vless (XRay) commands

testxray() {
  if command -v systemctl > /dev/null; then
    systemctl status xray
  elif command -v rc-service > /dev/null; then
    rc-service xray status
  fi

  pivpn vless list
  pivpn vless -l
  pivpn vless clients

  pivpn vless add \
    --link "vless://aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee@example.org:8443?encryption=none&security=tls&sni=example.org&type=ws&host=example.org&path=%2Fws#CI-Test"
  pivpn vless enable CI-Test
  pivpn vless -off CI-Test
  pivpn vless -on CI-Test
  pivpn vless remove -y CI-Test

  pivpn vless -bk
  sudo ls ~pi/pivpnbackup/ | grep xraybackup
  pivpn vless -c
  pivpn vless -h

  exit 0
}

testxray
