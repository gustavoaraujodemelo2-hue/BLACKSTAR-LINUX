#!/usr/bin/env python3
"""Redact common personal identifiers from BLACKSTAR diagnostic streams."""
import ipaddress
import re
import sys
MAC = re.compile(r"(?i)(?<![0-9a-f])(?:[0-9a-f]{2}:){5}[0-9a-f]{2}(?![0-9a-f])")
UUID = re.compile(r"(?i)(?<![0-9a-f])[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}(?![0-9a-f])")
IPV4 = re.compile(r"(?<![0-9.])(?:[0-9]{1,3}\.){3}[0-9]{1,3}(?![0-9.])")
IPV6_CANDIDATE = re.compile(r"(?<![0-9A-Fa-f:])[0-9A-Fa-f:]{3,}(?![0-9A-Fa-f:])")
HOME = re.compile(r"(?<![A-Za-z0-9_.-])/home/[^/\s]+")
def redact_ipv6(match):
    candidate = match.group(0)
    if candidate.count(":") < 2:
        return candidate
    try:
        ipaddress.IPv6Address(candidate)
    except ValueError:
        return candidate
    return "[IPV6-REDACTED]"
for line in sys.stdin:
    line = MAC.sub("[MAC-REDACTED]", line)
    line = UUID.sub("[UUID-REDACTED]", line)
    line = IPV4.sub("[IP-REDACTED]", line)
    line = IPV6_CANDIDATE.sub(redact_ipv6, line)
    line = HOME.sub("/home/[USER]", line)
    sys.stdout.write(line)
