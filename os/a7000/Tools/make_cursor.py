#!/usr/bin/env python3

arrow = b"""
    1100000000000000
    1011000000000000
    1000110000000000
    1000001100000000
    1000000011000000
    1000001100000000
    1000110000000000
    1011000000000000
    1100000000000000
    0000000000000000
    0000000000000000
    0000000000000000
    0000000000000000
    0000000000000000
    0000000000000000
    0000000000000000
    """

lines = arrow.strip().split(b"\n")
data = []

for line in lines:

    line = line.strip()
    if len(line) < 32:
        line += b"0" * (32 - len(line))
    
    d = []
    s = 0
    v = 0

    for c in line:
        v |= (c - 48) << s
        s += 2
        if s == 8:
            d.append("0x%02x," % v)
            s = 0
            v = 0

    data.append(d)
    data.append(d)

print("const char hwcursor[] = {")

for line in data:

    print("    " + " ".join(line))

print("    };")
