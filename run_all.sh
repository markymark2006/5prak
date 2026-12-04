#!/bin/bash
set -e

mkdir -p task1 task2 task3

# === ЗАДАЧА 1 ===
cat << 'PY' > task1/asm.py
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
PY

cat << 'PY' > task1/interp.py
import argparse, xml.etree.ElementTree as ET
def decode_cmd(chunk):
    val = int.from_bytes(chunk, 'little')
    a = val & 0x3F
    if a == 26: return {'A': a, 'B': (val >> 6) & 0x7F, 'C': (val >> 13) & 0x7FFFFFF}
    if a in (46, 59): return {'A': a, 'B': (val >> 6) & 0x7F, 'C': (val >> 13) & 0x7F}
    if a == 49: return {'A': a, 'B': (val >> 6) & 0x7FFF, 'C': (val >> 21) & 0x7F, 'D': (val >> 28) & 0x7F}
p = argparse.ArgumentParser()
p.add_argument('bin'); p.add_argument('dump'); p.add_argument('start', type=int); p.add_argument('end', type=int)
args = p.parse_args()
mem, regs = [0] * 4096, [0] * 128
code = open(args.bin, 'rb').read()
for i, b in enumerate(code): mem[i] = b
pc = 0
while pc < len(code):
    cmd = decode_cmd(bytes(mem[pc:pc+6]))
    a = cmd['A']
    if a == 26:
        c = cmd['C']
        if c & (1 << 26): c -= (1 << 27)
        regs[cmd['B']] = c
    elif a == 46: regs[cmd['B']] = mem[regs[cmd['C']]]
    elif a == 49: mem[regs[cmd['C']] + cmd['B']] = regs[cmd['D']]
    elif a == 59: mem[regs[cmd['B']]] = abs(regs[cmd['C']])
    pc += 6
root = ET.Element('memory')
for addr in range(args.start, args.end + 1):
    ET.SubElement(root, 'cell', address=str(addr)).text = str(mem[addr])
tree = ET.ElementTree(root)
ET.indent(tree, space="  ")
tree.write(args.dump, encoding='utf-8', xml_declaration=True)
PY

cat << 'ASM' > task1/prog.asm
LOAD 10, 300
LOAD 1, 134217723
WRITE 0, 10, 1
LOAD 1, 12
WRITE 1, 10, 1
LOAD 1, 134217695
WRITE 2, 10, 1
LOAD 1, 0
WRITE 3, 10, 1
LOAD 1, 7
WRITE 4, 10, 1
LOAD 1, 134217727
WRITE 5, 10, 1
LOAD 1, 99
WRITE 6, 10, 1
LOAD 1, 134217686
WRITE 7, 10, 1
LOAD 2, 300
READ 3, 2
LOAD 4, 400
ABS 4, 3
LOAD 2, 301
READ 3, 2
LOAD 4, 401
ABS 4, 3
LOAD 2, 302
READ 3, 2
LOAD 4, 402
ABS 4, 3
LOAD 2, 303
READ 3, 2
LOAD 4, 403
ABS 4, 3
LOAD 2, 304
READ 3, 2
LOAD 4, 404
ABS 4, 3
LOAD 2, 305
READ 3, 2
LOAD 4, 405
ABS 4, 3
LOAD 2, 306
READ 3, 2
LOAD 4, 406
ABS 4, 3
LOAD 2, 307
READ 3, 2
LOAD 4, 407
ABS 4, 3
ASM

# === ЗАДАЧА 2 ===
cat << 'PY' > task2/asm.py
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
PY

cat << 'PY' > task2/interp.py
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
PY

python3 -c '
import json
prog = []
for i, v in enumerate([0, 1, 1, 0, 1, 0, 1, 1]):
    prog += [{"A": 24, "B": v}, {"A": 24, "B": 200 + i}, {"A": 38}]
    prog += [{"A": 24, "B": 153}, {"A": 24, "B": 210 + i}, {"A": 38}]
    prog += [{"A": 24, "B": 200 + i}, {"A": 61, "B": 0, "C": 10}]
json.dump(prog, open("task2/prog.json", "w"), indent=2)
'

# === ЗАДАЧА 3 ===
cat << 'PY' > task3/asm.py
import csv, argparse
def encode_cmd(a, b):
    if a in (143, 251, 48): return ((a & 0xFF) | ((b & 0x7FFFFFFF) << 8)).to_bytes(5, 'little')
    if a == 227: return ((a & 0xFF) | ((b & 0x7FF) << 8)).to_bytes(3, 'little')
p = argparse.ArgumentParser()
p.add_argument('src'); p.add_argument('out')
args = p.parse_args()
ir = [(int(r[0]), int(r[1])) for r in csv.reader(open(args.src, encoding='utf-8')) if r and not r[0].strip().startswith('#')]
open(args.out, 'wb').write(b''.join(encode_cmd(a, b) for a, b in ir))
PY

cat << 'PY' > task3/interp.py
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
PY

cat << 'CSV' > task3/prog.csv
143,2147483633
251,300
143,0
251,301
143,42
251,302
143,2147483647
251,303
143,9
251,304
48,300
251,300
48,301
251,301
48,302
251,302
48,303
251,303
48,304
251,304
CSV

echo "=== РЕЗУЛЬТАТ ЗАДАЧИ 1 (XML) ==="
python3 task1/asm.py task1/prog.asm task1/prog.bin
python3 task1/interp.py task1/prog.bin task1/dump.xml 400 407
cat task1/dump.xml

echo -e "\n=== РЕЗУЛЬТАТ ЗАДАЧИ 2 (CSV) ==="
python3 task2/asm.py task2/prog.json task2/prog.bin
python3 task2/interp.py task2/prog.bin task2/dump.csv 200 207
cat task2/dump.csv

echo -e "\n=== РЕЗУЛЬТАТ ЗАДАЧИ 3 (JSON) ==="
python3 task3/asm.py task3/prog.csv task3/prog.bin
python3 task3/interp.py task3/prog.bin task3/dump.json 300 304
cat task3/dump.json
