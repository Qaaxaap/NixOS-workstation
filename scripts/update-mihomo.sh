#!/usr/bin/env bash
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "usage: $0 <subscription-url>" >&2
  exit 1
fi

url=$1
out=/var/lib/mihomo/config.yaml
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

curl -fsSL -H 'User-Agent: mihomo.party/v2.0.4 (clash.meta)' "$url" -o "$tmp"

# 机场要求不要覆写 DNS 配置。这里只改运行必需的三项：
# listen 换成系统 DNS 能访问的 53 端口，ipv6 关闭避免解析出 v6，
# default-nameserver 固定为公共 IP 以打破 system 自解析循环。
# 另外把 OpenFrp 客户端与隧道域名的规则放到最前面：frpc 到 frps 节点的
# 控制连接不能走代理，否则隧道会反复断开，公网访问报 Not allowed at this time。
# frpc 以专用 UID 运行。tun.exclude-uid 让它绕开 TUN 和 TProxy，避免隧道进入
# 每 40 秒重连一次的状态。UID 被排除后不再经过 mihomo，所以这些域名必须由
# dns.fake-ip-filter 返回真实 IP。改 modules/frpc.nix 的 frpcUid 时同步改这里。
nix run nixpkgs#yq-go -- -i '
  .["mixed-port"] = 7890 |
  .["external-controller"] = "127.0.0.1:9090" |
  .tun.enable = true |
  .tun.stack = "mixed" |
  .tun["auto-route"] = true |
  .tun["auto-redirect"] = true |
  .tun["auto-detect-interface"] = true |
  .tun["exclude-uid"] = ((.tun["exclude-uid"] // []) + [397]) |
  .tun["dns-hijack"] = ["any:53", "tcp://any:53"] |
  .tun["route-exclude-address"] = ["::/0", "100.64.0.0/10", "fd7a:115c:a1e0::/48", "192.168.0.0/16", "10.0.0.0/8", "172.16.0.0/12"] |
  .tun.mtu = 1500 |
  .dns.listen = "127.0.0.1:53" |
  .dns.ipv6 = false |
  .dns["default-nameserver"] = ["223.5.5.5", "119.29.29.29"] |
  .dns["fake-ip-filter"] = ((.dns["fake-ip-filter"] // []) + [
    "+.ofalias.com",
    "+.ofalias.net",
    "+.openfrp.net",
    "+.naids.com"
  ]) |
  .rules = [
    "PROCESS-NAME,frpc-of,DIRECT",
    "DOMAIN-SUFFIX,ofalias.com,DIRECT",
    "DOMAIN-SUFFIX,ofalias.net,DIRECT",
    "DOMAIN-SUFFIX,naids.com,DIRECT",
    "DOMAIN-SUFFIX,openfrp.net,DIRECT",
    "IP-CIDR,100.64.0.0/10,DIRECT",
    "IP-CIDR6,fd7a:115c:a1e0::/48,DIRECT"
  ] + (.rules // [])
' "$tmp"

install -m 600 "$tmp" "$out"
systemctl restart mihomo
echo "config updated: $out"
