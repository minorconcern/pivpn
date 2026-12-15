#!/usr/bin/env python3
"""Manage XRay/VLESS nodes and generate an XRay client configuration for PiVPN.

This helper is installed to /usr/local/lib/pivpn/xray_config.py by the PiVPN
installer.  The shell scripts in /opt/pivpn/xray are thin wrappers around it.

Storage layout:
  /etc/pivpn/xray/nodes.json          imported VLESS nodes and active selection
  /etc/pivpn/xray/setupVars.conf      PiVPN settings (xrayPORT, xrayLISTEN, ...)
  /usr/local/etc/xray/config.json     generated XRay configuration
"""

import argparse
import base64
import json
import os
import re
import sys
import tempfile
import time
from datetime import datetime, timezone
from urllib.parse import parse_qs, unquote, urlsplit

SETUP_VARS_FILE = os.environ.get(
    "PIVPN_XRAY_SETUP_VARS", "/etc/pivpn/xray/setupVars.conf"
)
NODES_FILE = os.environ.get("PIVPN_XRAY_NODES", "/etc/pivpn/xray/nodes.json")
CONFIG_FILE = os.environ.get(
    "PIVPN_XRAY_CONFIG", "/usr/local/etc/xray/config.json"
)
SUBSCRIPTIONS_FILE = os.environ.get(
    "PIVPN_XRAY_SUBSCRIPTIONS", "/etc/pivpn/xray/subscriptions.list"
)

DEFAULT_PORT = 10808
DEFAULT_TPROXY_PORT = 12345
DEFAULT_LISTEN = "127.0.0.1"

PRIVATE_CIDRS = [
    "127.0.0.0/8",
    "10.0.0.0/8",
    "172.16.0.0/12",
    "192.168.0.0/16",
    "169.254.0.0/16",
    "::1/128",
    "fc00::/7",
    "fe80::/10",
]


class HelperError(Exception):
    pass


def read_setup_vars():
    values = {}
    if not os.path.isfile(SETUP_VARS_FILE):
        return values
    with open(SETUP_VARS_FILE, "r", encoding="utf-8") as handle:
        for line in handle:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            value = value.strip()
            if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                value = value[1:-1]
            values[key.strip()] = value
    return values


def parse_port(value, default, name):
    if value is None or value == "":
        return default
    try:
        port = int(value)
    except ValueError:
        raise HelperError("Invalid %s: %s" % (name, value))
    if port < 1 or port > 65535:
        raise HelperError("Invalid %s: %s" % (name, value))
    return port


def get_settings():
    setup = read_setup_vars()
    socks_port = parse_port(setup.get("xrayPORT"), DEFAULT_PORT, "xrayPORT")
    http_port = parse_port(
        setup.get("xrayHTTPPORT"), socks_port + 1, "xrayHTTPPORT"
    )
    tproxy_port = parse_port(
        setup.get("xrayTPROXYPORT"), DEFAULT_TPROXY_PORT, "xrayTPROXYPORT"
    )
    listen = setup.get("xrayLISTEN") or DEFAULT_LISTEN
    dns_servers = []
    raw_dns = setup.get("xrayDNS", "").replace(",", " ")
    if raw_dns.strip():
        for value in raw_dns.split():
            if value and value not in dns_servers:
                dns_servers.append(value)
    else:
        for key in ("pivpnDNS1", "pivpnDNS2"):
            value = setup.get(key, "").strip()
            if value and value not in dns_servers:
                dns_servers.append(value)
    return {
        "socks_port": socks_port,
        "http_port": http_port,
        "tproxy_port": tproxy_port,
        "listen": listen,
        "dns_servers": dns_servers,
    }


def atomic_write(path, content, mode=0o600):
    directory = os.path.dirname(path)
    if directory:
        os.makedirs(directory, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(dir=directory, prefix=".xray-tmp-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(content)
        os.chmod(tmp_path, mode)
        os.replace(tmp_path, path)
    except Exception:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise


def load_meta():
    if not os.path.isfile(NODES_FILE):
        return {"version": 1, "active": None, "nodes": []}
    try:
        with open(NODES_FILE, "r", encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError) as exc:
        raise HelperError("Unable to read %s: %s" % (NODES_FILE, exc))
    if not isinstance(data, dict):
        raise HelperError("Invalid nodes file format")
    data.setdefault("version", 1)
    data.setdefault("active", None)
    data.setdefault("nodes", [])
    return data


def save_meta(meta):
    atomic_write(
        NODES_FILE,
        json.dumps(meta, indent=2, ensure_ascii=False) + "\n",
        mode=0o600,
    )


def extract_links(content):
    content = content.lstrip("\ufeff")
    if "vless://" not in content:
        compact = re.sub(r"\s+", "", content)
        compact = compact.replace("-", "+").replace("_", "/")
        compact += "=" * (-len(compact) % 4)
        try:
            decoded = base64.b64decode(compact, validate=False).decode(
                "utf-8", errors="replace"
            )
            if "vless://" in decoded:
                content = decoded
        except Exception:
            pass
    links = []
    for match in re.findall(r"vless://[^\s\"'<>]+", content):
        link = match.rstrip(".,;")
        if link and link not in links:
            links.append(link)
    return links


def slugify(text, fallback="node"):
    slug = re.sub(r"[^A-Za-z0-9._-]+", "-", text or "")
    slug = slug.strip("-._")[:48]
    return slug or fallback


def parse_vless_link(link):
    parts = urlsplit(link)
    if parts.scheme != "vless":
        raise HelperError("Not a vless:// link")
    uuid = unquote(parts.username or "")
    if not uuid:
        raise HelperError("Missing UUID in link")
    host = parts.hostname
    if not host:
        raise HelperError("Missing server address in link")
    try:
        port = parts.port
    except ValueError:
        raise HelperError("Invalid port in link")
    if not port or port < 1 or port > 65535:
        raise HelperError("Missing or invalid port in link")

    query = parse_qs(parts.query, keep_blank_values=True)

    def param(*names):
        for name in names:
            values = query.get(name)
            if values:
                return values[0]
        return ""

    remark = unquote(parts.fragment).strip()
    if not remark:
        remark = "%s:%s" % (host, port)

    network = (param("type", "network", "net") or "tcp").lower()
    security = (param("security") or "none").lower()
    encryption = param("encryption") or "none"
    flow = param("flow")
    sni = param("sni", "serverName", "peer")
    fp = param("fp", "fingerprint")
    host_header = param("host")
    path = param("path")
    alpn = param("alpn")
    pbk = param("pbk", "publicKey")
    sid = param("sid", "shortId")
    spx = param("spx", "spiderX")
    service_name = param("serviceName")
    authority = param("authority")
    mode = param("mode")
    header_type = param("headerType")
    seed = param("seed")
    allow_insecure = param("allowInsecure", "insecure").lower() in (
        "1",
        "true",
        "yes",
    )

    if network in ("http", "h2"):
        raise HelperError(
            "Legacy HTTP transport was removed in XRay-core; "
            "migrate the server to XHTTP and update the link"
        )
    if network == "quic":
        raise HelperError(
            "Legacy QUIC transport was removed in XRay-core; "
            "migrate the server to XHTTP and update the link"
        )
    if network == "kcp" and (
        (header_type and header_type != "none") or seed
    ):
        raise HelperError(
            "Legacy KCP header/seed options were removed in XRay-core; "
            "migrate the server/link to finalmask UDP options"
        )

    supported_networks = (
        "tcp",
        "raw",
        "ws",
        "grpc",
        "httpupgrade",
        "xhttp",
        "splithttp",
        "kcp",
    )
    if network not in supported_networks:
        raise HelperError("Unsupported transport type: %s" % network)

    if security == "reality" and network not in (
        "tcp",
        "raw",
        "xhttp",
        "splithttp",
        "grpc",
    ):
        raise HelperError(
            "REALITY only supports tcp, xhttp and grpc transports"
        )

    user = {
        "id": uuid,
        "encryption": encryption,
    }
    if flow:
        user["flow"] = flow

    outbound = {
        "tag": "",
        "protocol": "vless",
        "settings": {
            "vnext": [
                {
                    "address": host,
                    "port": port,
                    "users": [user],
                }
            ]
        },
    }

    stream = {"network": "tcp", "security": "none"}
    if network in ("tcp", "raw"):
        stream["network"] = "tcp"
        if header_type and header_type != "none":
            header = {"type": header_type}
            if header_type == "http":
                request = {}
                if path:
                    request["path"] = [path]
                if host_header:
                    request["headers"] = {
                        "Host": [h.strip() for h in host_header.split(",") if h.strip()]
                    }
                header["request"] = request
            stream["tcpSettings"] = {"header": header}
    elif network == "ws":
        stream["network"] = "ws"
        ws_settings = {"path": path or "/"}
        if host_header:
            ws_settings["host"] = host_header
        stream["wsSettings"] = ws_settings
    elif network == "grpc":
        stream["network"] = "grpc"
        grpc_settings = {"serviceName": service_name or path or ""}
        if authority:
            grpc_settings["authority"] = authority
        if mode == "multi":
            grpc_settings["multiMode"] = True
        stream["grpcSettings"] = grpc_settings
    elif network == "httpupgrade":
        stream["network"] = "httpupgrade"
        httpupgrade_settings = {"path": path or "/"}
        if host_header:
            httpupgrade_settings["host"] = host_header
        stream["httpupgradeSettings"] = httpupgrade_settings
    elif network in ("xhttp", "splithttp"):
        stream["network"] = "xhttp"
        xhttp_settings = {"path": path or "/"}
        if host_header:
            xhttp_settings["host"] = host_header
        if mode:
            xhttp_settings["mode"] = mode
        stream["xhttpSettings"] = xhttp_settings
    elif network == "kcp":
        stream["network"] = "kcp"
        stream["kcpSettings"] = {}

    if security == "tls":
        tls_settings = {"serverName": sni or host_header or host}
        if fp:
            tls_settings["fingerprint"] = fp
        if allow_insecure:
            tls_settings["allowInsecure"] = True
        if alpn:
            tls_settings["alpn"] = [
                item.strip() for item in alpn.split(",") if item.strip()
            ]
        stream["security"] = "tls"
        stream["tlsSettings"] = tls_settings
    elif security == "reality":
        reality_settings = {
            "serverName": sni or host_header or host,
            "fingerprint": fp or "chrome",
            "shortId": sid or "",
            "spiderX": spx or "/",
        }
        if not pbk:
            raise HelperError("Reality link is missing publicKey (pbk)")
        reality_settings["publicKey"] = pbk
        stream["security"] = "reality"
        stream["realitySettings"] = reality_settings
    elif security in ("", "none"):
        stream["security"] = "none"
    else:
        raise HelperError("Unsupported security type: %s" % security)

    outbound["streamSettings"] = stream
    return {
        "outbound": outbound,
        "remark": remark,
        "address": host,
        "port": port,
        "uuid": uuid,
        "network": stream["network"],
        "security": stream["security"],
    }


def resolve_selector(meta, selector):
    nodes = meta["nodes"]
    for node in nodes:
        if node.get("tag") == selector:
            return node
    matches = [node for node in nodes if node.get("remark") == selector]
    if len(matches) == 1:
        return matches[0]
    if len(matches) > 1:
        raise HelperError(
            "Selector '%s' is ambiguous; use the tag instead" % selector
        )
    lower = selector.lower()
    matches = [
        node for node in nodes if node.get("remark", "").lower() == lower
    ]
    if len(matches) == 1:
        return matches[0]
    if selector.isdigit():
        index = int(selector)
        if 1 <= index <= len(nodes):
            return nodes[index - 1]
    raise HelperError("Node '%s' not found" % selector)


def active_node(meta):
    active = meta.get("active")
    if not active:
        return None
    for node in meta["nodes"]:
        if node.get("tag") == active and node.get("enabled", True):
            return node
    return None


def build_config(meta):
    settings = get_settings()
    outbounds = []
    enabled_nodes = [
        node for node in meta["nodes"] if node.get("enabled", True)
    ]
    for node in enabled_nodes:
        parsed = parse_vless_link(node["link"])
        outbound = parsed["outbound"]
        outbound["tag"] = node["tag"]
        outbounds.append(outbound)
    outbounds.append(
        {
            "tag": "direct",
            "protocol": "freedom",
            "settings": {"domainStrategy": "UseIP"},
        }
    )
    outbounds.append({"tag": "block", "protocol": "blackhole", "settings": {}})

    active = active_node(meta)
    active_tag = active["tag"] if active else "block"

    inbounds = [
        {
            "tag": "socks-in",
            "listen": settings["listen"],
            "port": settings["socks_port"],
            "protocol": "socks",
            "settings": {"auth": "noauth", "udp": True},
            "sniffing": {
                "enabled": True,
                "destOverride": ["http", "tls", "quic"],
            },
        },
        {
            "tag": "http-in",
            "listen": settings["listen"],
            "port": settings["http_port"],
            "protocol": "http",
            "settings": {"timeout": 0},
            "sniffing": {
                "enabled": True,
                "destOverride": ["http", "tls", "quic"],
            },
        },
        {
            "tag": "transparent-in",
            "listen": settings["listen"],
            "port": settings["tproxy_port"],
            "protocol": "dokodemo-door",
            "settings": {"network": "tcp", "followRedirect": True},
            "sniffing": {
                "enabled": True,
                "destOverride": ["http", "tls", "quic"],
            },
        },
    ]

    routing_rules = [
        {
            "type": "field",
            "ip": PRIVATE_CIDRS,
            "outboundTag": "direct",
        },
        {
            "type": "field",
            "inboundTag": ["socks-in", "http-in", "transparent-in"],
            "outboundTag": active_tag,
        },
    ]

    config = {
        "log": {
            "loglevel": "warning",
            "access": "/var/log/xray/access.log",
            "error": "/var/log/xray/error.log",
        },
        "inbounds": inbounds,
        "outbounds": outbounds,
        "routing": {"domainStrategy": "AsIs", "rules": routing_rules},
    }
    if settings["dns_servers"]:
        config["dns"] = {
            "servers": settings["dns_servers"],
            "queryStrategy": "UseIP",
        }
    return config, active_tag


def write_config(meta):
    config, _ = build_config(meta)
    atomic_write(
        CONFIG_FILE,
        json.dumps(config, indent=2, ensure_ascii=False) + "\n",
        mode=0o600,
    )
    return config


def format_source(origin):
    if origin.startswith("vless://"):
        return "link"
    parts = urlsplit(origin)
    if parts.scheme and parts.netloc:
        return "%s://%s" % (parts.scheme, parts.netloc)
    return origin


def record_subscription(origin):
    timestamp = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    try:
        directory = os.path.dirname(SUBSCRIPTIONS_FILE)
        if directory:
            os.makedirs(directory, exist_ok=True)
        fd = os.open(
            SUBSCRIPTIONS_FILE,
            os.O_WRONLY | os.O_CREAT | os.O_APPEND,
            0o600,
        )
        with os.fdopen(fd, "a", encoding="utf-8") as handle:
            handle.write("%s %s\n" % (timestamp, origin))
    except OSError as exc:
        print(
            "::: Warning: unable to record subscription source: %s" % exc,
            file=sys.stderr,
        )


def cmd_init(args):
    meta = load_meta()
    if not os.path.isfile(NODES_FILE):
        save_meta(meta)
    write_config(meta)
    nodes = len(meta.get("nodes", []))
    print("::: Initialised XRay config (%d node(s))" % nodes)
    return 0


def cmd_import(args):
    origin = args.origin.strip()
    if not origin:
        raise HelperError("Empty subscription URL or vless:// link")
    if origin.startswith("vless://"):
        content = origin
    else:
        if not args.content_file:
            raise HelperError("Missing subscription content")
        if args.content_file == "-":
            content = sys.stdin.read()
        else:
            with open(args.content_file, "r", encoding="utf-8", errors="replace") as handle:
                content = handle.read()

    links = extract_links(content)
    if not links:
        raise HelperError(
            "No vless:// links found. The subscription may be invalid or unsupported."
        )

    meta = load_meta()
    existing_links = {node.get("link"): node for node in meta["nodes"]}
    existing_tags = {node.get("tag") for node in meta["nodes"]}
    used_tags = set(existing_tags) | {"direct", "block"}
    added = []
    errors = []

    for link in links:
        if link in existing_links:
            node = existing_links[link]
            print(
                "::: Skipping duplicate link already imported as '%s'"
                % node.get("tag")
            )
            continue
        try:
            parsed = parse_vless_link(link)
        except HelperError as exc:
            errors.append("%s (%s)" % (exc, link[:48]))
            continue
        remark = args.name if (args.name and len(links) == 1) else parsed["remark"]
        base = slugify(remark)
        tag = base
        counter = 2
        while tag in used_tags:
            tag = "%s-%d" % (base, counter)
            counter += 1
        used_tags.add(tag)
        now = int(time.time())
        node = {
            "tag": tag,
            "remark": remark,
            "origin": origin,
            "link": link,
            "enabled": True,
            "added": now,
            "added_at": datetime.fromtimestamp(now, timezone.utc).strftime(
                "%Y-%m-%dT%H:%M:%SZ"
            ),
            "address": parsed["address"],
            "port": parsed["port"],
            "network": parsed["network"],
            "security": parsed["security"],
        }
        meta["nodes"].append(node)
        added.append(node)
        print(
            "::: Imported node '%s' (%s:%s, %s/%s)"
            % (
                tag,
                parsed["address"],
                parsed["port"],
                parsed["network"],
                parsed["security"],
            )
        )

    for message in errors:
        print("::: Warning: skipping invalid link: %s" % message, file=sys.stderr)

    if not added:
        if errors and not existing_links:
            raise HelperError("No valid vless:// links could be imported")
        print("::: No new nodes were imported")
        return 0

    if not active_node(meta):
        meta["active"] = added[0]["tag"]
        print("::: Active node set to '%s'" % meta["active"])

    save_meta(meta)
    write_config(meta)
    record_subscription(origin)
    print(
        "::: Import complete (%d node(s) available, active: %s)"
        % (len(meta["nodes"]), meta.get("active") or "none")
    )
    return 0


def cmd_list(args):
    meta = load_meta()
    nodes = meta["nodes"]
    if not nodes:
        print("::: There are no VLESS nodes imported")
        return 0
    active = meta.get("active")
    header = ["#", "Active", "Enabled", "Tag", "Name", "Server", "Security/Transport", "Source"]
    rows = []
    for index, node in enumerate(nodes, 1):
        address = node.get("address", "?")
        port = node.get("port", "?")
        transfer = "%s/%s" % (
            node.get("security", "none"),
            node.get("network", "tcp"),
        )
        rows.append(
            [
                str(index),
                "*" if node.get("tag") == active else "",
                "yes" if node.get("enabled", True) else "no",
                str(node.get("tag", "")),
                str(node.get("remark", "")),
                "%s:%s" % (address, port),
                transfer,
                format_source(node.get("origin", "")),
            ]
        )
    all_rows = [header] + rows
    widths = []
    for col in range(len(header)):
        widths.append(max(len(row[col]) for row in all_rows))
    for row in all_rows:
        line = "  ".join(
            cell.ljust(widths[idx]) for idx, cell in enumerate(row)
        ).rstrip()
        print(line)
    if not active:
        print("::: No active node; traffic will be blocked")
    return 0


def cmd_status(args):
    meta = load_meta()
    active = active_node(meta)
    enabled = [n for n in meta["nodes"] if n.get("enabled", True)]
    total = len(meta["nodes"])
    print("Nodes imported: %d (enabled: %d)" % (total, len(enabled)))
    if active:
        print(
            "Active node: %s (%s:%s, %s/%s)"
            % (
                active.get("tag"),
                active.get("address", "?"),
                active.get("port", "?"),
                active.get("security", "none"),
                active.get("network", "tcp"),
            )
        )
    else:
        print("Active node: none (traffic is blocked)")
    return 0


def cmd_enable(args):
    meta = load_meta()
    node = resolve_selector(meta, args.selector)
    node["enabled"] = True
    meta["active"] = node["tag"]
    save_meta(meta)
    write_config(meta)
    print("::: Enabled and activated node '%s'" % node["tag"])
    return 0


def cmd_disable(args):
    meta = load_meta()
    node = resolve_selector(meta, args.selector)
    node["enabled"] = False
    if meta.get("active") == node["tag"]:
        meta["active"] = None
    save_meta(meta)
    write_config(meta)
    print("::: Disabled node '%s'" % node["tag"])
    if not active_node(meta):
        print("::: No active node remains; traffic is blocked until one is enabled")
    return 0


def cmd_remove(args):
    meta = load_meta()
    targets = []
    for selector in args.selectors:
        node = resolve_selector(meta, selector)
        if node not in targets:
            targets.append(node)
    removed_tags = []
    for node in targets:
        meta["nodes"].remove(node)
        removed_tags.append(node.get("tag"))
        if meta.get("active") == node.get("tag"):
            meta["active"] = None
    save_meta(meta)
    write_config(meta)
    print("::: Removed node(s): %s" % ", ".join(str(t) for t in removed_tags))
    if not active_node(meta):
        print("::: No active node remains; traffic is blocked until one is enabled")
    return 0


def cmd_regenerate(args):
    meta = load_meta()
    write_config(meta)
    print("::: Regenerated %s" % CONFIG_FILE)
    return 0


def build_parser():
    parser = argparse.ArgumentParser(description="PiVPN XRay/VLESS helper")
    sub = parser.add_subparsers(dest="command")

    p_init = sub.add_parser("init", help="Initialise nodes and XRay config")
    p_init.set_defaults(func=cmd_init)

    p_import = sub.add_parser("import", help="Import a subscription or link")
    p_import.add_argument(
        "--origin",
        required=True,
        help="Subscription URL or vless:// link",
    )
    p_import.add_argument(
        "--content-file",
        help="File containing fetched subscription data",
    )
    p_import.add_argument("--name", help="Optional name for a single link")
    p_import.set_defaults(func=cmd_import)

    p_list = sub.add_parser("list", help="List imported nodes")
    p_list.set_defaults(func=cmd_list)

    p_status = sub.add_parser("status", help="Show active node summary")
    p_status.set_defaults(func=cmd_status)

    p_enable = sub.add_parser("enable", help="Enable and activate a node")
    p_enable.add_argument("selector")
    p_enable.set_defaults(func=cmd_enable)

    p_disable = sub.add_parser("disable", help="Disable a node")
    p_disable.add_argument("selector")
    p_disable.set_defaults(func=cmd_disable)

    p_remove = sub.add_parser("remove", help="Remove one or more nodes")
    p_remove.add_argument("selectors", nargs="+")
    p_remove.set_defaults(func=cmd_remove)

    p_regen = sub.add_parser("regenerate", help="Regenerate XRay config")
    p_regen.set_defaults(func=cmd_regenerate)

    return parser


def main(argv=None):
    parser = build_parser()
    args = parser.parse_args(argv)
    if not getattr(args, "func", None):
        parser.print_help()
        return 2
    try:
        return args.func(args)
    except HelperError as exc:
        print("::: Error: %s" % exc, file=sys.stderr)
        return 1
    except OSError as exc:
        print("::: Error: %s" % exc, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
