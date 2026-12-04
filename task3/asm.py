import csv, argparse
def encode_cmd(a, b):
    if a in (143, 251, 48): return ((a & 0xFF) | ((b & 0x7FFFFFFF) << 8)).to_bytes(5, 'little')
    if a == 227: return ((a & 0xFF) | ((b & 0x7FF) << 8)).to_bytes(3, 'little')
p = argparse.ArgumentParser()
p.add_argument('src'); p.add_argument('out')
args = p.parse_args()
ir = [(int(r[0]), int(r[1])) for r in csv.reader(open(args.src, encoding='utf-8')) if r and not r[0].strip().startswith('#')]
open(args.out, 'wb').write(b''.join(encode_cmd(a, b) for a, b in ir))
