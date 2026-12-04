import json, argparse
def encode_cmd(cmd):
    a = cmd['A']
    if a == 24: return ((a & 0x3F) | ((cmd['B'] & 0xFF) << 6)).to_bytes(2, 'little')
    if a == 46: return ((a & 0x3F) | ((cmd['B'] & 0x7FFFFFFF) << 6)).to_bytes(5, 'little')
    if a == 38: return (a & 0x3F).to_bytes(1, 'little')
    if a == 61: return ((a & 0x3F) | ((cmd['B'] & 0x7FF) << 6) | ((cmd['C'] & 0x7FF) << 17)).to_bytes(4, 'little')
p = argparse.ArgumentParser()
p.add_argument('src'); p.add_argument('out')
args = p.parse_args()
ir = json.load(open(args.src, encoding='utf-8'))
open(args.out, 'wb').write(b''.join(encode_cmd(c) for c in ir))
