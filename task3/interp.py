import json, argparse
p = argparse.ArgumentParser()
p.add_argument('bin'); p.add_argument('dump'); p.add_argument('start', type=int); p.add_argument('end', type=int)
args = p.parse_args()
mem, acc = [0] * 4096, 0
code = open(args.bin, 'rb').read()
for i, b in enumerate(code): mem[i] = b
pc = 0
while pc < len(code):
    a = mem[pc]
    if a == 143:
        val = int.from_bytes(bytes(mem[pc:pc+5]), 'little')
        b = (val >> 8) & 0x7FFFFFFF
        if b & (1 << 30): b -= (1 << 31)
        acc = b; pc += 5
    elif a == 227:
        val = int.from_bytes(bytes(mem[pc:pc+3]), 'little')
        acc = mem[acc + ((val >> 8) & 0x7FF)]; pc += 3
    elif a == 251:
        val = int.from_bytes(bytes(mem[pc:pc+5]), 'little')
        mem[(val >> 8) & 0x7FFFFFFF] = acc; pc += 5
    elif a == 48:
        val = int.from_bytes(bytes(mem[pc:pc+5]), 'little')
        v = mem[(val >> 8) & 0x7FFFFFFF]
        acc = 1 if v > 0 else (-1 if v < 0 else 0); pc += 5
dump = {str(addr): mem[addr] for addr in range(args.start, args.end + 1)}
json.dump(dump, open(args.dump, 'w', encoding='utf-8'), indent=2)
