"""Static lift of a contiguous big-endian PPC text section. No embedded decoder."""
import argparse
import json
from pathlib import Path
import struct


def sx(n, bits):
    return n - (1 << bits) if n >> (bits - 1) else n


def lift(data, base, out):
    if not data or len(data) % 4 or base < 4 or base % 4 or base + len(data) >= 2**32:
        raise ValueError("invalid guest range")
    pcs = range(base, base + len(data), 4)
    functions = {base}
    graph = {}
    code = ['#include "sdk.hpp"', 'namespace sdk {',
            'void run_guest(Runtime& rt, Cpu& c) {', 'auto &r = c.r;',
            'Address target = 0;', f'goto L{base};']
    for pc, (w,) in zip(pcs, struct.iter_unpack(">I", data)):
        op, t, a, b = w >> 26, w >> 21 & 31, w >> 16 & 31, w >> 11 & 31
        imm = sx(w & 65535, 16)
        x = f'r[{a}]' if a else 'Word(0)'
        ea = f'Address({x} + ({imm}))'
        nxt = pc + 4
        edges = [nxt]
        if op in (14, 15):
            stmt = f'r[{t}] = {x} + Word({imm * (65536 if op == 15 else 1)}LL);'
        elif op == 31 and w & 2047 == 532:
            stmt = f'r[{t}] = r[{a}] + r[{b}];'
        elif op == 11 and t == 0:
            stmt = f'c.eq = Address(r[{a}]) == Address({imm});'
        elif op == 32:
            stmt = f'r[{t}] = rt.memory.load({ea});'
        elif op == 36:
            stmt = f'rt.memory.store({ea}, Address(r[{t}]));'
        elif op == 18 and not w & 2:
            dest = pc + sx(w & 0x3fffffc, 26)
            edges = [dest]
            stmt = f'goto L{dest};'
            if w & 1:
                functions.add(dest)
                edges.append(nxt)
                stmt = f'c.lr = {nxt}; ' + stmt
        elif op == 16 and t in (4, 12) and a == 2 and not w & 3:
            dest = pc + sx(w & 65532, 16)
            edges.append(dest)
            stmt = f'if ({"!" if t == 4 else ""}c.eq) goto L{dest};'
        elif w in (0x4e800020, 0x4e800420, 0x4e800421):
            reg = 'lr' if w == 0x4e800020 else 'ctr'
            edges = [reg]
            stmt = f'target = Address(c.{reg}) & ~3u; '
            if w & 1:
                stmt += f'c.lr = {nxt}; '
                edges.append(nxt)
            stmt += 'goto dispatch;'
        elif op == 31 and b == 0 and a in (8, 9) and w & 2047 in (678, 934):
            reg = 'lr' if a == 8 else 'ctr'
            stmt = f'c.{reg} = r[{t}];' if w & 2047 == 934 else f'r[{t}] = c.{reg};'
        elif op == 4 and w & 2047 == 780 and b == 0:
            stmt = f'c.v[{t}].fill({sx(a,5) & 255});'
        elif op == 4 and w & 2047 == 0:
            stmt = f'c.v[{t}] = addBytes(c.v[{a}], c.v[{b}]);'
        elif op == 31 and w & 2047 == 462:
            stmt = f'rt.memory.storeVector(Address({x} + r[{b}]), c.v[{t}]);'
        elif w == 0x44000002:
            stmt = 'rt.syscall(c);'
        else:
            raise ValueError(f'unsupported instruction {w:08x} at {pc:08x}')
        if any(isinstance(v,int) and v not in pcs for v in edges):
            raise ValueError(f'branch or fallthrough outside section at {pc:08x}')
        graph[pc] = dict(word=f'{w:08x}', edges=edges, line=len(code)+1)
        code.append(f'L{pc}: {stmt}')
    code.extend(['dispatch:', 'switch(target) {', 'case 0: return;'])
    code.extend(f'case {pc}: goto L{pc};' for pc in pcs)
    code.append("""default: throw std::out_of_range("indirect guest branch");
}
}
}
extern "C" int guest_demo() {
    sdk::Runtime rt(0x130000,32);
    sdk::Cpu c{};
    c.r[4] = 0x130000;
    sdk::run_guest(rt,c);
    return int(c.r[3]);
}
""")
    out.mkdir(parents=True, exist_ok=True)
    (out / 'guest.cpp').write_text('\n'.join(code))
    (out / 'map.json').write_text(json.dumps(dict(entries=sorted(functions),
                                                 instructions=graph), indent=2))


if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('text', type=Path)
    p.add_argument('--base', required=True, type=lambda s: int(s,0))
    p.add_argument('--output', type=Path, required=True)
    args = p.parse_args()
    lift(args.text.read_bytes(), args.base, args.output)
