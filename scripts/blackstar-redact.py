#!/usr/bin/env python3
"""Redact common personal identifiers and secrets from BRASIL Linux diagnostic streams."""
import ipaddress
import os
import re
import sys

MAC = re.compile(r"(?i)(?<![0-9a-f])(?:[0-9a-f]{2}:){5}[0-9a-f]{2}(?![0-9a-f])")
UUID = re.compile(r"(?i)(?<![0-9a-f])[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}(?![0-9a-f])")
IPV4 = re.compile(r"(?<![0-9.])(?:[0-9]{1,3}\.){3}[0-9]{1,3}(?![0-9.])")
IPV6_CANDIDATE = re.compile(r"(?<![0-9A-Fa-f:])[0-9A-Fa-f:]{3,}(?![0-9A-Fa-f:])")
HOME = re.compile(r"(?<![A-Za-z0-9_.-])/home/[^/\s]+")
ROOT_PATH = re.compile(r"(?<![A-Za-z0-9_.-])/root(?=/|[\s]|$)")
EMAIL = re.compile(r"(?i)\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b")
SECRET_ASSIGNMENT = re.compile(
    r"(?i)\b(password|passwd|passphrase|psk|token|access[_-]?token|refresh[_-]?token|"
    r"api[_-]?key|secret|authorization|cookie)\b(\s*[:=]\s*)"
    r'(?:[Bb]earer\s+[^\s,;]+|"[^"]*"|\'[^\']*\'|[^\s,;]+)'
)
BEARER = re.compile(r"(?i)\bBearer\s+[A-Za-z0-9._~+/=-]{12,}")
URL_CREDENTIALS = re.compile(r"(?i)(https?://)[^/@\s:]+:[^/@\s]+@")
SSID = re.compile(r'(?i)\bssid\b(\s*[:=]\s*)("[^"]*"|\'[^\']*\'|[^\s,;]+)')
SERIAL = re.compile(r"(?i)\b(serial(?:[_ -]?number|[_ -]?no)?)\b(\s*[:=]\s*)[^\s,;]+")
MACHINE_ID = re.compile(r"(?i)(?<![0-9a-f])[0-9a-f]{32}(?![0-9a-f])")

def redact_ipv6(match):
    candidate = match.group(0)
    if candidate.count(":") < 2:
        return candidate
    try:
        ipaddress.IPv6Address(candidate)
    except ValueError:
        return candidate
    return "[IPV6-REDACTED]"

hostname = os.environ.get("BLACKSTAR_REDACT_HOSTNAME", "").strip()
hostname_pattern = None
if len(hostname) >= 4 and hostname.lower() not in {"localhost", "debian", "blackstar", "brasil", "linux"}:
    hostname_pattern = re.compile(
        r"(?i)(?<![A-Za-z0-9_.-])" + re.escape(hostname) + r"(?![A-Za-z0-9_.-])"
    )

for line in sys.stdin:
    line = MAC.sub("[MAC-REDACTED]", line)
    line = UUID.sub("[UUID-REDACTED]", line)
    line = IPV4.sub("[IP-REDACTED]", line)
    line = IPV6_CANDIDATE.sub(redact_ipv6, line)
    line = HOME.sub("/home/[USER]", line)
    line = URL_CREDENTIALS.sub(r"\1[REDACTED-CREDENTIALS]@", line)
    line = EMAIL.sub("[EMAIL-REDACTED]", line)
    line = ROOT_PATH.sub("/root/[ROOT]", line)
    line = SECRET_ASSIGNMENT.sub(lambda m: m.group(1) + m.group(2) + "[SECRET-REDACTED]", line)
    line = BEARER.sub("Bearer [SECRET-REDACTED]", line)
    line = SSID.sub(lambda m: "SSID" + m.group(1) + "[SSID-REDACTED]", line)
    line = SERIAL.sub(lambda m: m.group(1) + m.group(2) + "[SERIAL-REDACTED]", line)
    line = MACHINE_ID.sub("[MACHINE-ID-REDACTED]", line)
    if hostname_pattern:
        line = hostname_pattern.sub("[HOSTNAME-REDACTED]", line)
    sys.stdout.write(line)
