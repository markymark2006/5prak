import argparse
def parse_line(line):
    line = line.split(';')[0].strip()
    if not line: return None
    parts = line.replace(',', ' ').split()
    m, args = parts[0].upper(), [int(x) for x in parts[1:]]
    if m == 'LOAD':  return {'A': 26, 'B': args[0], 'C': args[1]}
    if m == 'READ':  return {'A': 46, 'B': args[0], 'C': args[1]}
    if m == 'WRITE': return {'A': 49, 'B': args[0], 'C': args[1], 'D': args[2]}
    if m == 'ABS':   return {'A': 59, 'B': args[0], 'C': args[1]}
    raise ValueError(f"Unknown: {m}")
def encode_cmd(cmd):
    a = cmd['A']
    if a == 26: val = (a & 0x3F) | ((cmd['B'] & 0x7F) << 6) | ((cmd['C'] & 0x7FFFFFF) << 13)
    elif a in (46, 59): val = (a & 0x3F) | ((cmd['B'] & 0x7F) << 6) | ((cmd['C'] & 0x7F) << 13)
    elif a == 49: val = (a & 0x3F) | ((cmd['B'] & 0x7FFF) << 6) | ((cmd['C'] & 0x7F) << 21) | ((cmd['D'] & 0x7F) << 28)
    return val.to_bytes(6, 'little')
p = argparse.ArgumentParser()
p.add_argument('src'); p.add_argument('out')
args = p.parse_args()
ir = [c for line in open(args.src, encoding='utf-8') if (c := parse_line(line))]
open(args.out, 'wb').write(b''.join(encode_cmd(c) for c in ir))
