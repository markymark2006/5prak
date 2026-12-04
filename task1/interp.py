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
