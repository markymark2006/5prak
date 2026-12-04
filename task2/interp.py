import csv, argparse
p = argparse.ArgumentParser()
p.add_argument('bin'); p.add_argument('dump'); p.add_argument('start', type=int); p.add_argument('end', type=int)
args = p.parse_args()
mem, stack = [0] * 4096, []
code = open(args.bin, 'rb').read()
for i, b in enumerate(code): mem[i] = b
pc = 0
while pc < len(code):
    a = mem[pc] & 0x3F
    if a == 24:
        val = int.from_bytes(bytes(mem[pc:pc+2]), 'little')
        stack.append((val >> 6) & 0xFF); pc += 2
    elif a == 46:
        val = int.from_bytes(bytes(mem[pc:pc+5]), 'little')
        stack.append(mem[(val >> 6) & 0x7FFFFFFF]); pc += 5
    elif a == 38:
        addr = stack.pop(); mem[addr] = stack.pop(); pc += 1
    elif a == 61:
        val = int.from_bytes(bytes(mem[pc:pc+4]), 'little')
        b, c = (val >> 6) & 0x7FF, (val >> 17) & 0x7FF
        op1 = stack.pop()
        mem[op1 + b] = op1 ** mem[op1 + c]; pc += 4
with open(args.dump, 'w', newline='', encoding='utf-8') as f:
    w = csv.writer(f); w.writerow(['address', 'value'])
    for addr in range(args.start, args.end + 1): w.writerow([addr, mem[addr]])
