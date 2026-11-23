#!/usr/bin/env python3
"""Small 6502 disassembler and reference finder for the King's Knight PRG ROM.

    dis.py range C000 C040      disassemble from an address (CPU addresses, $8000-$FFFF)
    dis.py refs 9F [9A ...]     every instruction that names a zero page / absolute address,
                                with a few instructions of context

The scan for references is linear from each possible start, so a hit can be data that happens
to look like an instruction: treat hits as leads until a trace confirms them.
"""
import glob
import os
import sys

MODES = {
    "imp": (1, "{op}"), "acc": (1, "{op} A"), "imm": (2, "{op} #${b:02X}"),
    "zp": (2, "{op} ${b:02X}"), "zpx": (2, "{op} ${b:02X},X"), "zpy": (2, "{op} ${b:02X},Y"),
    "izx": (2, "{op} (${b:02X},X)"), "izy": (2, "{op} (${b:02X}),Y"),
    "abs": (3, "{op} ${w:04X}"), "abx": (3, "{op} ${w:04X},X"), "aby": (3, "{op} ${w:04X},Y"),
    "ind": (3, "{op} (${w:04X})"), "rel": (2, "{op} ${t:04X}"),
}

OPS = {}


def _add(op, pairs):
    for code, mode in pairs:
        OPS[code] = (op, mode)


for i, op in enumerate(["ORA", "AND", "EOR", "ADC", "STA", "LDA", "CMP", "SBC"]):
    base = i * 0x20
    _add(op, [(base + 0x01, "izx"), (base + 0x05, "zp"), (base + 0x0D, "abs"),
              (base + 0x11, "izy"), (base + 0x15, "zpx"), (base + 0x19, "aby"),
              (base + 0x1D, "abx")])
    if op != "STA":
        _add(op, [(base + 0x09, "imm")])
for i, op in enumerate(["ASL", "ROL", "LSR", "ROR"]):
    base = i * 0x20
    _add(op, [(base + 0x06, "zp"), (base + 0x0A, "acc"), (base + 0x0E, "abs"),
              (base + 0x16, "zpx"), (base + 0x1E, "abx")])
_add("BIT", [(0x24, "zp"), (0x2C, "abs")])
_add("STX", [(0x86, "zp"), (0x8E, "abs"), (0x96, "zpy")])
_add("STY", [(0x84, "zp"), (0x8C, "abs"), (0x94, "zpx")])
_add("LDX", [(0xA2, "imm"), (0xA6, "zp"), (0xAE, "abs"), (0xB6, "zpy"), (0xBE, "aby")])
_add("LDY", [(0xA0, "imm"), (0xA4, "zp"), (0xAC, "abs"), (0xB4, "zpx"), (0xBC, "abx")])
_add("CPX", [(0xE0, "imm"), (0xE4, "zp"), (0xEC, "abs")])
_add("CPY", [(0xC0, "imm"), (0xC4, "zp"), (0xCC, "abs")])
_add("DEC", [(0xC6, "zp"), (0xCE, "abs"), (0xD6, "zpx"), (0xDE, "abx")])
_add("INC", [(0xE6, "zp"), (0xEE, "abs"), (0xF6, "zpx"), (0xFE, "abx")])
_add("JMP", [(0x4C, "abs"), (0x6C, "ind")])
_add("JSR", [(0x20, "abs")])
for code, op in [(0x10, "BPL"), (0x30, "BMI"), (0x50, "BVC"), (0x70, "BVS"),
                 (0x90, "BCC"), (0xB0, "BCS"), (0xD0, "BNE"), (0xF0, "BEQ")]:
    OPS[code] = (op, "rel")
for code, op in [(0x00, "BRK"), (0x08, "PHP"), (0x18, "CLC"), (0x28, "PLP"), (0x38, "SEC"),
                 (0x40, "RTI"), (0x48, "PHA"), (0x58, "CLI"), (0x60, "RTS"), (0x68, "PLA"),
                 (0x78, "SEI"), (0x88, "DEY"), (0x8A, "TXA"), (0x98, "TYA"), (0x9A, "TXS"),
                 (0xA8, "TAY"), (0xAA, "TAX"), (0xB8, "CLV"), (0xBA, "TSX"), (0xC8, "INY"),
                 (0xCA, "DEX"), (0xD8, "CLD"), (0xE8, "INX"), (0xEA, "NOP"), (0xF8, "SED")]:
    OPS[code] = (op, "imp")


def load(path=None):
    path = path or glob.glob(os.path.join(os.path.dirname(__file__), "..", "*.nes"))[0]
    with open(path, "rb") as f:
        data = f.read()
    return data[16:16 + data[4] * 0x4000]


def decode(prg, pc):
    """Return (length, text, operand address or None); None if the byte is not an opcode."""
    off = pc - 0x8000
    if off >= len(prg) or prg[off] not in OPS:
        return None
    op, mode = OPS[prg[off]]
    size, fmt = MODES[mode]
    if off + size > len(prg):
        return None
    b = prg[off + 1] if size > 1 else 0
    w = b | (prg[off + 2] << 8) if size == 3 else 0
    t = (pc + 2 + (b - 256 if b > 127 else b)) & 0xFFFF
    target = b if mode in ("zp", "zpx", "zpy", "izx", "izy") else w if size == 3 else None
    return size, fmt.format(op=op, b=b, w=w, t=t), target


def listing(prg, start, end):
    pc = start
    while pc < end:
        d = decode(prg, pc)
        if d is None:
            print(f"{pc:04X}  .byte ${prg[pc - 0x8000]:02X}")
            pc += 1
            continue
        size, text, _ = d
        raw = " ".join(f"{x:02X}" for x in prg[pc - 0x8000:pc - 0x8000 + size])
        print(f"{pc:04X}  {raw:<9} {text}")
        pc += size


def refs(prg, addrs):
    for pc in range(0x8000, 0x8000 + len(prg)):
        d = decode(prg, pc)
        if d and d[2] in addrs and "#" not in d[1]:
            print(f"{pc:04X}  {d[1]}")


def main():
    prg = load()
    cmd = sys.argv[1]
    if cmd == "range":
        listing(prg, int(sys.argv[2], 16), int(sys.argv[3], 16))
    elif cmd == "refs":
        refs(prg, {int(a, 16) for a in sys.argv[2:]})


if __name__ == "__main__":
    main()
