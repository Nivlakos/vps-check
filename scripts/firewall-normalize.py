#!/usr/bin/env python3
"""Normalize iptables-save counters/timestamp only; preserve rule order."""
import re, sys
for line in sys.stdin:
    line = re.sub(r'\s*\[\d+:\d+\]', '', line.rstrip('\n'))
    line = re.sub(r' on (?:Mon|Tue|Wed|Thu|Fri|Sat|Sun) .*$', '', line)
    print(line)
