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

----
## Complete XRay / VLESS usage guide

This is the end-to-end guide for installing, configuring, and using the XRay/VLESS client mode. PiVPN normally accepts incoming VPN connections; in XRay mode the Pi instead runs XRay as an outbound **VLESS client** that connects to a server from your subscription. Local applications or hotspot clients send traffic to one of the proxies on the Pi, and XRay forwards it through the active VLESS node.

```text
local app / hotspot client
  -> SOCKS5 127.0.0.1:10808
  -> HTTP   127.0.0.1:10809
  -> TCP transparent redirect 127.0.0.1:12345
  -> XRay active VLESS outbound
  -> upstream VLESS server -> internet
```

### Requirements

* A supported PiVPN platform (Ubuntu/Debian with systemd, or Alpine with OpenRC).
* A supported CPU architecture: `amd64`/`x86_64`, `arm64`/`aarch64`, `armhf`/`armv7l`, or `i386`/`i686`.
* `sudo` or root access. The installer installs `python3` and `ca-certificates` if missing.
* Outbound HTTPS access to GitHub (to download XRay-core) and to your subscription URL. For offline installation, download an official XRay-core zip in advance and pass `--xray-bundle <zipfile>`. The zip must contain the `xray` binary at its root; `geoip.dat` and `geosite.dat` are installed as well when present.
* A subscription URL that returns plain text or Base64-encoded `vless://` links, or individual `vless://` links.

Supported VLESS settings include:
* Security: TLS (`security=tls`), REALITY (`security=reality`), or none.
* Transports: `tcp`/`raw` (including HTTP header obfuscation), `ws`, `grpc`, `httpupgrade`, `xhttp`/`splithttp`, and plain `kcp`.
* REALITY only supports `tcp`, `xhttp` and `grpc`.

Current XRay-core releases no longer support the legacy `http`/`h2` and `quic` transports or KCP links using `headerType`/`seed`. Such links are skipped with a warning during import while valid links in the same subscription are still imported.

### 1. Install PiVPN with XRay mode

#### Interactive installation

Run the installer from a checked-out repository:

```shell
sudo bash auto_install/install.sh
```

If you are installing from a fork or development branch, pass the repository URL and branch to the installer so the matching PiVPN scripts are downloaded into `/usr/local/src/pivpn`:

```shell
sudo bash auto_install/install.sh \
  --giturl https://github.com/your-account/pivpn.git \
  --gitbranch xray
```

In the VPN selection dialog choose **XRay**. Complete the normal network interface, static IP and user questions. XRay defaults to listening on `127.0.0.1` with ports `10808` (SOCKS5), `10809` (HTTP) and `12345` (transparent TCP redirect).

The installer creates:
* `/usr/local/bin/xray` and `/usr/local/lib/pivpn/xray_config.py`
* `/usr/local/etc/xray/config.json`
* `/var/log/xray/`
* `/etc/pivpn/xray/setupVars.conf`, `/etc/pivpn/xray/nodes.json` and `/etc/pivpn/xray/subscriptions.list`
* `xray.service` for systemd, or `/etc/init.d/xray` for OpenRC
* the `pivpn vless` (and `pivpn xray`) management commands

#### Unattended installation

Copy the example configuration and edit it:

```shell
cp examples/unattended_xray_example.conf my_xray.conf
```

At a minimum set `IPv4dev`, `IPv4addr`, `IPv4gw`, `install_user` and the XRay settings:

```ini
VPN=xray
xrayPORT=10808
xrayHTTPPORT=10809
xrayTPROXYPORT=12345
xrayLISTEN=127.0.0.1
xrayDNS="1.1.1.1 1.0.0.1"
xraySUBSCRIPTION="https://example.com/subscription"
```

`xraySUBSCRIPTION` is optional. If set, it may be a subscription URL or a single `vless://` link and is imported automatically at the end of installation. Leave it empty to import nodes later.

Run the installer:

```shell
sudo bash auto_install/install.sh --unattended my_xray.conf
```

For offline installation:

```shell
sudo bash auto_install/install.sh \
  --unattended my_xray.conf \
  --xray-bundle /path/to/Xray-linux-arm64-v8a.zip
```

Check the service after installation:

```shell
sudo systemctl status xray
sudo journalctl -u xray -n 100 --no-pager
```

On Alpine, use `sudo rc-service xray status` and `sudo rc-service xray restart` instead of `systemctl`.

### 2. Configure XRay settings

Runtime settings live in `/etc/pivpn/xray/setupVars.conf`:

| Setting | Default | Description |
|---|---|---|
| `xrayPORT` | `10808` | SOCKS5 proxy listen port |
| `xrayHTTPPORT` | `10809` | HTTP proxy listen port |
| `xrayTPROXYPORT` | `12345` | Transparent TCP redirect `dokodemo-door` port |
| `xrayLISTEN` | `127.0.0.1` | Listen address for all proxy inbounds. Use `0.0.0.0` or a LAN/hotspot IP only when you intend to accept connections from other devices. |
| `xrayDNS` | `1.1.1.1 1.0.0.1` | DNS servers written into the generated XRay config (space- or comma-separated). |
| `xraySUBSCRIPTION` | empty | Optional subscription/link imported during unattended installation. |

The three ports must be distinct. After editing `setupVars.conf`, regenerate the config and restart XRay:

```shell
sudo python3 /usr/local/lib/pivpn/xray_config.py regenerate
sudo systemctl restart xray
```

All three proxy inbounds are unauthenticated. The default `127.0.0.1` is local-only. If you set `xrayLISTEN=0.0.0.0` or a LAN address, restrict the proxy ports with a firewall so only trusted LAN/hotspot interfaces can reach them.

### 3. Import a subscription or VLESS link

Add a subscription URL (plain or Base64-encoded response):

```shell
sudo pivpn vless add --subscription 'https://example.com/subscription'
```

Add a single link:

```shell
sudo pivpn vless add --link 'vless://UUID@host:443?encryption=none&security=tls&sni=host&type=tcp#MyNode'
```

`--name` overrides the node name when importing a single link:

```shell
sudo pivpn vless add \
  --link 'vless://UUID@host:443?encryption=none&security=tls&type=ws&path=%2Fws#MyNode' \
  --name MyNode
```

Interactive mode prompts for a subscription URL or `vless://` link:

```shell
sudo pivpn vless add
```

Importer behavior:
* Downloads subscriptions with several browser/client `User-Agent` values and follows HTTP redirects with `curl`.
* Accepts both raw link lists and Base64-encoded link lists.
* Skips duplicate links that are already imported.
* Warns about and skips malformed or unsupported links while continuing with valid links.
* Activates the first imported node automatically when no node is active.
* Stores full node metadata in `/etc/pivpn/xray/nodes.json` and subscription origins in `/etc/pivpn/xray/subscriptions.list` (mode `0600`). `pivpn vless list` and `pivpn vless debug` redact subscription paths/tokens.
* Validates the generated config with `xray -test -config`. If validation or the service restart fails, the previous `config.json` and `nodes.json` are restored.

If `pivpn vless add --subscription` cannot download the URL, verify connectivity from the Pi (`curl -v <url>`) and verify the URL has not expired. As a fallback, obtain a `vless://` link from the provider and import it with `--link`.

### 4. Inspect and switch nodes

```shell
# Show all imported nodes with index, active marker, tag, name, server, transport and redacted source
sudo pivpn vless list

# Show XRay service status, version, active node, listen address and proxy ports
sudo pivpn vless clients

# Enable and activate a node
sudo pivpn vless enable 1
sudo pivpn vless enable MyNode
sudo pivpn vless on MyNode

# Disable a node. If it is active, traffic is switched to the block outbound.
sudo pivpn vless off MyNode
sudo pivpn vless disable MyNode

# Remove one or more nodes; -y skips confirmation
sudo pivpn vless remove -y 2
sudo pivpn vless remove MyNode OtherNode
```

A node can be selected by its index from `pivpn vless list`, its tag, or its remark/name. If two nodes have the same name, use the tag. Tags are created from the node name, sanitized to letters/digits/`._-`, and suffixed with `-2`, `-3`, etc. on collisions; `direct` and `block` are reserved.

If no node is active (for example after removing or disabling the active node), XRay routes proxy traffic to a `block` outbound. Enable another node with `pivpn vless on <node>` or `pivpn vless enable <node>` to restore traffic.

### 5. Verify and use the local proxy

Check your normal IP, then compare with the proxy IP:

```shell
curl https://ifconfig.me

# SOCKS5 proxy (--socks5-hostname resolves DNS through the proxy / remote side)
curl --socks5-hostname 127.0.0.1:10808 https://ifconfig.me

# HTTP proxy
curl -x http://127.0.0.1:10809 https://ifconfig.me
```

Configure applications to use one of these proxies:
* SOCKS5: `127.0.0.1:10808` (or `socks5h://127.0.0.1:10808` where the app supports URL syntax)
* HTTP/HTTPS proxy: `127.0.0.1:10809`

Use SOCKS5 with remote DNS resolution (`socks5h` / `--socks5-hostname`) when you want DNS lookups to go with proxied traffic rather than being resolved locally.

To expose the proxy to another device on your LAN or hotspot:
1. Set `xrayLISTEN=0.0.0.0` (or the Pi's LAN/hotspot IP) in `/etc/pivpn/xray/setupVars.conf`.
2. Regenerate the config and restart XRay.
3. Allow the proxy port(s) only from the trusted interface in your firewall.

Example UFW rules on a `wlan0` hotspot interface:

```shell
sudo ufw allow in on wlan0 to any port 10808 proto tcp
sudo ufw allow in on wlan0 to any port 10808 proto udp
sudo ufw allow in on wlan0 to any port 10809 proto tcp
sudo ufw allow in on wlan0 to any port 12345 proto tcp
```

Do not expose ports `10808`, `10809` or `12345` to the public internet; XRay's local inbounds do not require authentication.

### 6. Use the Pi 4 as a VPN hotspot (Ubuntu Server)

XRay does not create a WiFi access point by itself. PiVPN installs and manages XRay, but `hostapd`, `dnsmasq`, Netplan/NetworkManager and hotspot firewall rules must be configured manually. The examples below use `wlan0` for the WiFi AP, `eth0` for the upstream internet interface and `192.168.10.1/24` for the hotspot subnet. Replace interface names and addresses to match your system.

#### 6.1 Prepare the WiFi interface and packages

Install `hostapd` and `dnsmasq`, and stop NetworkManager from managing `wlan0` if NetworkManager is present:

```shell
sudo apt-get update
sudo apt-get install -y hostapd dnsmasq

# Only if NetworkManager is installed:
printf '[keyfile]\nunmanaged-devices=interface-name:wlan0\n' \
  | sudo tee /etc/NetworkManager/conf.d/99-pivpn-hotspot.conf
sudo systemctl reload NetworkManager 2>/dev/null || true
```

Assign a static address to `wlan0` with Netplan, for example `/etc/netplan/60-wlan-hotspot.yaml`:

```yaml
network:
  version: 2
  wifis:
    wlan0:
      dhcp4: no
      addresses: [192.168.10.1/24]
```

Apply it:

```shell
sudo chmod 600 /etc/netplan/60-wlan-hotspot.yaml
sudo netplan apply
```

#### 6.2 Configure hostapd

Create `/etc/hostapd/hostapd.conf`:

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

Point the service at this file, unmask hostapd if needed and enable it:

```shell
sudo sed -i 's|^#*DAEMON_CONF=.*|DAEMON_CONF="/etc/hostapd/hostapd.conf"|' \
  /etc/default/hostapd
sudo systemctl unmask hostapd 2>/dev/null || true
sudo systemctl enable --now hostapd
```

#### 6.3 Configure dnsmasq DHCP/DNS

Create `/etc/dnsmasq.d/pivpn-hotspot.conf`:

```ini
interface=wlan0
bind-interfaces
dhcp-range=192.168.10.10,192.168.10.50,255.255.255.0,24h
dhcp-option=3,192.168.10.1
dhcp-option=6,192.168.10.1
```

Check the configuration and enable the service:

```shell
sudo dnsmasq --test
sudo systemctl enable --now dnsmasq
```

#### 6.4 Make XRay reachable and import a node

If you have not already done so, import a subscription and activate a node:

```shell
sudo pivpn vless add --subscription 'https://example.com/subscription'
sudo pivpn vless list
```

Then allow hotspot devices to reach XRay by setting `xrayLISTEN` to the hotspot address or all interfaces:

```shell
sudo sed -i 's/^xrayLISTEN=.*/xrayLISTEN=192.168.10.1/' \
  /etc/pivpn/xray/setupVars.conf
# Or use 0.0.0.0 if clients also need to reach the proxy on other interfaces:
# sudo sed -i 's/^xrayLISTEN=.*/xrayLISTEN=0.0.0.0/' \
#   /etc/pivpn/xray/setupVars.conf

sudo python3 /usr/local/lib/pivpn/xray_config.py regenerate
sudo systemctl restart xray
```

You can use `192.168.10.1` when clients connect only through the hotspot interface; use `0.0.0.0` if you also want LAN devices to use the proxy, and restrict access with firewall rules.

#### 6.5 Option A: clients use the Pi as a proxy (recommended)

On the phone/laptop connected to the PiVPN-VLESS WiFi, configure:
* SOCKS5 proxy: `192.168.10.1:10808`, preferably with remote DNS (`socks5h://192.168.10.1:10808`)
* HTTP proxy: `192.168.10.1:10809`

Allow the proxy ports in UFW or iptables as shown in section 5. This mode does not require forwarding the clients' packets; XRay accepts the client connections on the Pi and makes the outbound VLESS connection itself. Using SOCKS5 with remote DNS also avoids DNS leaking to the local network/ISP.

#### 6.6 Option B: transparent TCP redirect (no client proxy configuration)

XRay's `transparent-in` inbound can accept redirected TCP connections on port `12345`. This captures TCP connections from `wlan0`, but it does **not** tunnel UDP or DNS transparently.

```shell
# Redirect all clients' TCP traffic to XRay's transparent inbound
sudo iptables -t nat -A PREROUTING -i wlan0 -p tcp -j REDIRECT --to-ports 12345

# Ensure clients cannot bypass the tunnel through direct forwarding of
# non-redirected protocols (UDP, etc.). DHCP/DNS to the Pi itself are local
# INPUT traffic and are not blocked by this FORWARD rule.
sudo iptables -I FORWARD -i wlan0 -j DROP
```

No `MASQUERADE` rule is needed for redirected TCP: XRay terminates the connection locally and opens the VLESS outbound connection itself. Only add `POSTROUTING ... MASQUERADE` if you intentionally want clients' non-tunneled forwarded traffic to go directly out `eth0`; in that case those protocols bypass VLESS and you must decide whether that leakage is acceptable.

Persist the firewall rules with `netfilter-persistent save`/`iptables-persistent`, or add them to your existing firewall management. If you use UFW, also allow DHCP and DNS to the Pi and the redirect port from `wlan0`:

```shell
sudo ufw allow in on wlan0 to any port 67 proto udp
sudo ufw allow in on wlan0 to any port 53
sudo ufw allow in on wlan0 to any port 12345 proto tcp
```

DNS caveat: clients send DNS queries to `dnsmasq` on the Pi (`192.168.10.1:53`), and `dnsmasq` normally forwards those queries directly to upstream resolvers rather than through VLESS. For leak-free DNS, use proxy mode from section 6.5 with `socks5h`/remote DNS, or configure clients/apps to send DNS through the proxy. Transparent TCP redirect cannot tunnel UDP-based protocols or DNS over UDP.

#### 6.7 Verify hotspot operation

```shell
sudo systemctl status hostapd dnsmasq xray
sudo pivpn vless clients
sudo iptables -t nat -S PREROUTING
```

Connect a phone/laptop to the WiFi and test:
* In proxy mode, configure the SOCKS5/HTTP proxy on the client and open `https://ifconfig.me`; it should show the VLESS server's IP.
* In transparent mode, open `https://ifconfig.me` from the client; TCP should use the VLESS server's IP. Check `sudo journalctl -u xray -n 50 --no-pager` if connections fail.

### 7. Diagnostics, backups and uninstallation

#### Debug output

```shell
sudo pivpn vless debug
```

The debug report includes PiVPN branch/commit information, redacted XRay settings, node list, config with UUIDs redacted, `xray -test -config` output, XRay version, service status/journal and directory listings. The report is saved to `/tmp/debug.log`.

Useful direct checks:

```shell
sudo /usr/local/bin/xray -test -config /usr/local/etc/xray/config.json
sudo systemctl status xray
sudo journalctl -u xray -n 100 --no-pager
sudo /usr/local/bin/xray version
```

On Alpine use `sudo rc-service xray status` and `sudo rc-service xray restart`.

#### Backup and restore

```shell
sudo pivpn vless backup
```

The backup archive is written to `${install_home}/pivpnbackup/<timestamp>-pivpnxraybackup.tgz` and contains:
* `/etc/pivpn/xray` (settings, node metadata, subscription list)
* `/usr/local/etc/xray` (generated config)
* `/var/log/xray` (logs, if present)

To restore, extract the archive as root, then regenerate the config and restart XRay:

```shell
sudo tar xzpf /home/<user>/pivpnbackup/<timestamp>-pivpnxraybackup.tgz -C /
sudo python3 /usr/local/lib/pivpn/xray_config.py regenerate
sudo systemctl restart xray
sudo pivpn vless clients
```

#### Uninstall

```shell
sudo pivpn vless uninstall
```

When multiple protocols are installed, `pivpn vless uninstall` (or `pivpn -u`) shows a selection dialog; you can also pass the protocol name to `scripts/uninstall.sh`. Uninstalling XRay stops/disables the service, removes the XRay binary, helper, service unit, config, logs, and `/etc/pivpn/xray`, and cleans up shared PiVPN files only when no other VPN protocol remains. The script asks before purging packages that PiVPN installed (for example `python3` or `ca-certificates`).

### 8. Troubleshooting

* **`pivpn vless add` fails to download a subscription:** Test `curl -fsSL '<url>'` on the Pi. Check DNS, clock/TLS and whether the subscription provider requires a specific User-Agent. You can still import a single link with `sudo pivpn vless add --link '...'`.
* **Importer skips links:** Warnings name the skipped link and reason. Legacy `http`/`h2`, `quic` and KCP links with `headerType`/`seed` are not supported by current XRay-core; ask the provider for an XHTTP or supported transport link, or import another node from the same subscription.
* **No traffic / `pivpn vless clients` shows no active node:** Run `sudo pivpn vless list`, then `sudo pivpn vless enable <node>`. If a node was disabled/removed and none remains active, XRay routes traffic to `block`.
* **Config test fails after an edit:** The management scripts validate config changes with `xray -test -config` and restore the previous config/nodes on failure. Run `sudo pivpn vless debug`, fix or re-import the node, or inspect `/usr/local/etc/xray/config.json`.
* **Service not running:** Check `sudo systemctl status xray` and `sudo journalctl -u xray -n 100 --no-pager`. Ensure `/var/log/xray` exists and is writable by the service user (the installer runs XRay as root and creates it).
* **Proxy works locally but not from hotspot/LAN:** Confirm `xrayLISTEN` is set to `0.0.0.0` or the hotspot/LAN IP, regenerate the config, restart XRay, and allow ports `10808`, `10809` and/or `12345` in the firewall for that interface. Check `sudo ss -lntp | grep xray`.
* **Client can reach Pi but websites time out:** Verify the active node works from the Pi itself with `curl --socks5-hostname 127.0.0.1:10808 https://ifconfig.me`. Check whether the subscription requires a specific SNI/REALITY public key or whether the server is reachable from the Pi.
* **Hotspot clients have DNS leaks or UDP failures:** This is expected with transparent TCP redirect. Use SOCKS5 `socks5h://192.168.10.1:10808` for remote DNS, or add application-level proxy configuration; UDP is not transparently tunneled.
* **Changing ports or `xrayLISTEN` has no effect:** Editing `setupVars.conf` alone does not rewrite `/usr/local/etc/xray/config.json`. Run `sudo python3 /usr/local/lib/pivpn/xray_config.py regenerate` and restart XRay after every settings change.

### 9. Security notes

* The local SOCKS5, HTTP and transparent inbounds have no authentication. Keep `xrayLISTEN=127.0.0.1` for local-only use, or firewall proxy ports to trusted interfaces when exposing them to a hotspot/LAN. Never expose them to the internet.
* XRay runs as root in the provided systemd/OpenRC service so it can bind ports and handle transparent redirects. Restrict configuration file permissions and access to the Pi accordingly.
* `nodes.json` and `subscriptions.list` can contain sensitive subscription URLs/UUIDs; they are created with mode `0600`. `pivpn vless list` and `pivpn vless debug` redact subscription paths/tokens and UUIDs, but protect backups as secrets.
* Use TLS/REALITY links where possible. Verify the subscription source and certificate/REALITY parameters with your provider; the importer trusts the parameters in the links you import.
* Test and persist hotspot firewall rules carefully. `xrayLISTEN=0.0.0.0` opens the unauthenticated proxy on every interface unless restricted by the firewall.
