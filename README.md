> [!WARNING]
> PiVPN is maintained on a best-effort basis, please read more about it [here](https://github.com/pivpn/pivpn/releases/tag/v4.6.1). Previous announcement is [here](https://github.com/pivpn/pivpn/releases/tag/v4.6.0).

![Pivpn Banner](pivpnbanner.png)

![Logos](logos.jpg)

**[PIVPN.IO](https://pivpn.io)** | **[DOCUMENTATION](https://docs.pivpn.io)**


[![Website shields.io](https://img.shields.io/website-up-down-green-red/https/pivpn.io.svg)](https://pivpn.io/)
[![Maintenance](https://img.shields.io/badge/Maintained%3F-yes-green.svg)](https://github.com/pivpn/pivpn/graphs/commit-activity)
[![Codacy Badge](https://api.codacy.com/project/badge/Grade/452112df3c2c435d93aacc113f546eae)](https://app.codacy.com/gh/pivpn/pivpn?utm_source=github.com&utm_medium=referral&utm_content=pivpn/pivpn&utm_campaign=Badge_Grade_Settings)
[![Build Status](https://travis-ci.com/pivpn/pivpn.svg?branch=master)](https://travis-ci.com/pivpn/pivpn)
[![Build Status](https://travis-ci.com/pivpn/pivpn.svg?branch=test)](https://travis-ci.com/pivpn/pivpn)
[![made-with-bash](https://img.shields.io/badge/Made%20with-Bash-1f425f.svg)](https://www.gnu.org/software/bash/)
[![Generic badge](https://img.shields.io/badge/status-page-blue.svg)](https://stats.uptimerobot.com/8X64yTjrJO)
[![semantic-release: angular](https://img.shields.io/badge/semantic--release-angular-e10079?logo=semantic-release)](https://github.com/semantic-release/semantic-release)

PiVPN is a set of shell scripts developed to easily turn your Raspberry Pi (TM) into a VPN server using two free, open-source protocols:
* [WireGuard](https://www.wireguard.com/)
* [OpenVPN](https://openvpn.net)

It also includes an optional **XRay / VLESS client mode** (`VPN=xray`) for importing VLESS subscriptions and routing local or hotspot traffic through an upstream VLESS server.

This script's primary mission in life is to allow a user to have as cost-effective as possible VPN at home without being a technical wizard, hence the design of PiVPN to work on a Raspberry Pi ($35) with a one-command installer followed by easy management of the VPN with the 'pivpn' command.  

That being said...

PiVPN should be, bar none, the simplest and fastest way to Install and set up an extremely secure **OpenVPN** or **WireGuard** server on your Raspberry Pi. You won't need a guide or tutorial as PiVPN will do it all for you in a fraction of the time with hardened security settings in place by default.  

We recommend running PiVPN on the latest RaspberryPi OS Lite image in a Raspberry Pi at your home so you can VPN into your network from not secure remote locations and safely use the internet. However, you can also use PiVPN in any Cloud Provider VPS running Ubuntu or Debian to assist those with untrustworthy ISPs. Running a VPN on a server elsewhere means you can connect to the VPN from home, and because your traffic will be getting out from the cloud/VPS provider, your ISP will only see encrypted traffic. 

PiVPN should also work with most Ubuntu and Debian based distributions, including those using UFW by default instead of raw iptables.	

----
## Installation

### Method 1 (standard)

```Shell
curl -L https://install.pivpn.io | bash
```

### Method 2 (direct link)

```Shell
curl https://raw.githubusercontent.com/pivpn/pivpn/master/auto_install/install.sh | bash
```

### Method 3 (clone repo)

```Shell
git clone https://github.com/pivpn/pivpn.git
bash pivpn/auto_install/install.sh
```

### To install from Test/Development branch

```shell
curl -L https://test.pivpn.io | TESTING= bash
```

### To install from custom git url and branch (for DEV)

This is inteded to be used when testing changes during
development and **not** for standard installations.
Without this the script will always checkout the master branch.

- Git repo can be pivpn or any other git repo (e.g. a fork).
- Git branch can be specified as required

```shell
# Syntax
git clone < customgitrepourl >
bash pivpn/auto_install/install.sh --giturl < customgitrepourl > --gitbranch < customgitbranch >

# Example
git clone https://github.com/userthatforked/pivpn.git
bash pivpn/auto_install/install.sh --giturl https://github.com/userthatforked/pivpn.git --gitbranch myfeaturebranch
```

The unattended setup config also supports a custom giturl and branch.

```shell
pivpnGitUrl="https://github.com/userthatforked/pivpn.git"
pivpnGitBranch="myfeaturebranch"
```

----
## XRay / VLESS client mode

When installing PiVPN interactively, choose **XRay** in the VPN selection dialog. In unattended mode use `VPN=xray` (see `examples/unattended_xray_example.conf`).

The installer:
* downloads the official XRay-core release for your architecture to `/usr/local/bin/xray` (use `--xray-bundle <zipfile>` for offline installs),
* installs `/usr/local/etc/xray/config.json` and a systemd service `xray.service` (OpenRC service on Alpine),
* stores its settings in `/etc/pivpn/xray/setupVars.conf` and imported nodes in `/etc/pivpn/xray/nodes.json`,
* installs the `pivpn vless` commands (or `pivpn xray`).

Default settings:

| Setting | Default | Meaning |
|---|---|---|
| `xrayPORT` | `10808` | Local SOCKS5 proxy port |
| `xrayHTTPPORT` | `10809` | Local HTTP proxy port |
| `xrayTPROXYPORT` | `12345` | Local TCP redirect/transparent proxy port |
| `xrayLISTEN` | `127.0.0.1` | Listen address for the local proxy inbounds |
| `xrayDNS` | `1.1.1.1 1.0.0.1` | DNS servers used by the generated XRay config |
| `xraySUBSCRIPTION` | empty | Optional subscription URL (or `vless://` link) imported during unattended installation |

### Managing VLESS nodes

```shell
# Import a subscription (base64 or plain vless:// links) or a single link
sudo pivpn vless add --subscription https://example.com/subscription
sudo pivpn vless add --link 'vless://UUID@host:443?...'
sudo pivpn vless add                       # interactive prompts

sudo pivpn vless list                      # list imported nodes
sudo pivpn vless clients                   # service and active-node status
sudo pivpn vless enable <index|tag|name>   # enable and activate a node
sudo pivpn vless off <index|tag|name>      # disable a node
sudo pivpn vless on <index|tag|name>       # enable and activate a node
sudo pivpn vless remove [-y] <node...>     # remove nodes
sudo pivpn vless debug                     # diagnostics (UUIDs/subscription redacted)
sudo pivpn vless backup                    # backup /etc/pivpn/xray and /usr/local/etc/xray
sudo pivpn vless uninstall
```

The first imported node is activated automatically. If no node is active, XRay routes
proxy traffic to a `block` outbound. Config changes are validated with
`xray -test -config` and rolled back automatically if invalid.

Current XRay-core releases no longer support the legacy `http`/`h2` and `quic`
transports, or KCP links using `headerType`/`seed`. The importer warns about and skips
such links while still importing the remaining valid links from the subscription.

Verify the local proxy:

```shell
curl --socks5-hostname 127.0.0.1:10808 https://ifconfig.me
curl -x http://127.0.0.1:10809 https://ifconfig.me
```

### Using the Pi 4 as a VPN hotspot (Ubuntu Server)

XRay is a client/proxy, while `hostapd` and `dnsmasq` provide the WiFi access point.
This part is configured manually: PiVPN installs and manages XRay, but does not
automatically reconfigure Netplan, hostapd or dnsmasq.

On Ubuntu Server, stop NetworkManager from managing `wlan0` (if it is installed),
assign a static address with Netplan and install the hotspot packages:

```shell
# Only if NetworkManager is installed:
printf '[keyfile]\nunmanaged-devices=interface-name:wlan0\n' \
  | sudo tee /etc/NetworkManager/conf.d/99-pivpn-hotspot.conf
sudo systemctl reload NetworkManager 2>/dev/null || true

sudo apt-get install -y hostapd dnsmasq
```

Example `/etc/netplan/60-wlan-hotspot.yaml`:

```yaml
network:
  version: 2
  wifis:
    wlan0:
      dhcp4: no
      addresses: [192.168.10.1/24]
```

Apply it with `sudo netplan apply`. `hostapd` manages the WiFi link itself.

`/etc/hostapd/hostapd.conf`:

```ini
interface=wlan0
driver=nl80211
ssid=PiVPN-VLESS
hw_mode=g
channel=6
wpa=2
wpa_passphrase=change-this-password
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
```

`/etc/dnsmasq.d/pivpn-hotspot.conf`:

```ini
interface=wlan0
bind-interfaces
dhcp-range=192.168.10.10,192.168.10.50,255.255.255.0,24h
dhcp-option=3,192.168.10.1
dhcp-option=6,192.168.10.1
```

Point the hostapd service at that config and enable both services:

```shell
sudo sed -i 's|^#*DAEMON_CONF=.*|DAEMON_CONF="/etc/hostapd/hostapd.conf"|' \
  /etc/default/hostapd
sudo systemctl unmask hostapd 2>/dev/null || true
sudo systemctl enable --now hostapd dnsmasq
```

Make XRay reachable on the hotspot interface by setting `xrayLISTEN=0.0.0.0`
(or `xrayLISTEN=192.168.10.1`) in `/etc/pivpn/xray/setupVars.conf`, then
regenerate the XRay config and restart the service:

```shell
sudo sed -i 's/^xrayLISTEN=.*/xrayLISTEN=0.0.0.0/' \
  /etc/pivpn/xray/setupVars.conf
sudo python3 /usr/local/lib/pivpn/xray_config.py regenerate
sudo systemctl restart xray
```

Clients on the hotspot can either use the Pi as a SOCKS5/HTTP proxy
(`192.168.10.1:10808` / `192.168.10.1:10809`), or you can redirect TCP traffic
transparently through XRay's `transparent-in` inbound:

```shell
sudo iptables -t nat -A PREROUTING -i wlan0 -p tcp -j REDIRECT --to-ports 12345
sudo iptables -t nat -A POSTROUTING -s 192.168.10.0/24 -o eth0 -j MASQUERADE
```

Replace `eth0` with the Pi's upstream internet interface. If a firewall is active,
allow DHCP/DNS and the proxy/redirect port on `wlan0` only (for example
`sudo ufw allow in on wlan0 to any port 67 proto udp`,
`sudo ufw allow in on wlan0 to any port 53`,
`sudo ufw allow in on wlan0 to any port 12345 proto tcp`).

Notes:
* `xrayLISTEN=0.0.0.0` exposes an unauthenticated proxy on all interfaces; use a firewall
  to allow the proxy/redirect port only from the hotspot or LAN interface. The default
  `127.0.0.1` is safe for local-only use.
* The transparent inbound handles TCP only. For apps that rely on UDP or need DNS through
  the tunnel, configure the client with the SOCKS5 proxy and remote DNS resolution
  (for example `socks5h://192.168.10.1:10808`). DNS queries sent to dnsmasq are not
  automatically tunnelled unless clients use the SOCKS5 proxy with remote DNS.
* Persist iptables rules (`iptables-persistent` / `netfilter-persistent save`) if they
  are not managed by another firewall.

----
## Feedback & Support

PiVPN is purely community-driven and its our objective for PiVPN to work for as many people as possible. We welcome any feedback on your experience.
Please be respectful and be aware PiVPN is maintained with volunteers free time!

### General Guidelines

* This project adheres to the Contributor Covenant [code of conduct](CODE_OF_CONDUCT.md). By participating, you are expected to uphold this code. Please report unacceptable behavior to any project maintainer.
* You can find our documentation at https://docs.pivpn.io
* Please read the pinned posts on [Github Discussions](https://github.com/pivpn/pivpn/discussions)
* Please search for similar [issues](https://github.com/pivpn/pivpn/issues?q=), you can search and apply filters that better match the problems you are facing. 
* Plase search for similar [Discussions](https://github.com/pivpn/pivpn/discussions)
* If you have not found the answer feel free to open an [issue](https://github.com/pivpn/pivpn/issues/new/choose) and we will do our best to help out
  * Please help us helping you and fill the template adequately providing the requested data **Even if it doesn't feel relevant to you**
* PiVPN team may close any Discussion/Issue without any warning if they don't follow the Guidelines

### Contact

Our prefered contact method is through [Github Discussions page](https://github.com/pivpn/pivpn/discussions)

But the you can also reach out at: 

* \#pivpn at [libera.chat](https://libera.chat) IRC network
* \#pivpn:matrix.org at [matrix.org](https://matrix.org)
* Reddit at [r/pivpn](https://www.reddit.com/r/pivpn/)

### Feature requests

Feature requests are very welcome, please do so at:

* [Feature requests](https://github.com/pivpn/pivpn/discussions/categories/feature-requests)

### Bug reports

* **Make sure the bug is not already reported** by searching on GitHub under [Issues](https://github.com/pivpn/pivpn/issues).
* If you could not find an open issue addressing the problem, [open a new one](https://github.com/pivpn/pivpn/issues/new/choose). 
  * Please provide all the data requested on the template **Even if it doesn't feel relevant to you** and, if possible, a **code sample** or an **executable test case** demonstrating the expected behavior that is not occurring.


### Pull Requests

* Open a new GitHub pull request towards the [test](https://github.com/pivpn/pivpn/tree/test) branch.
* Ensure the PR description clearly describes the problem and solution. Include the relevant issue number if applicable.
* Use the following [commit rules](https://github.com/angular/angular/blob/main/CONTRIBUTING.md#-commit-message-format).
* Use the following [code style rules](https://google.github.io/styleguide/shellguide.html). 
  * We suggest you to use the following [shfmt](https://github.com/mvdan/sh) command: `shfmt -i 2 -ci -sr -w -bn`

## Contributions

PiVPN is not taking donations but if you want to show your appreciation, then contribute or leave feedback on suggestions or improvements.

Contributions can come in all kinds of different ways! You don't need to be a developer to help out. 

* Please check the current [issues](https://github.com/pivpn/pivpn/issues) and [discussions](https://github.com/pivpn/pivpn/discussions). Maybe there is something you can help with
* [Documentation](https://github.com/pivpn/docs)! Documentation is never good enough! There is always something missing, or typos, or better English!
* Our [website](https://pivpn.io) is also Open Source. feel free to suggest any changes or improvements [here](https://github.com/pivpn/pivpn.io)
* Testing!!! Run pivpn in different ways, different systems, different configurations! Let us know if you find something!
* Assisting other users in any of our official channels is also very welcomed

Still, if you consider PiVPN useful and want to Donate instead, then consider donating to:

1. [PiVPN Contributors](https://github.com/pivpn/pivpn/graphs/contributors)
2. [OpenVPNSetup](https://github.com/StarshipEngineer/OpenVPN-Setup)
3. [pi-hole.net](https://github.com/pi-hole/pi-hole)
4. [OpenVPN](https://openvpn.net)
5. [WireGuard](https://www.wireguard.com/)
6. [EFF](https://www.eff.org/)
