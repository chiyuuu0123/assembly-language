"""Rebuild the project in a scratch directory, then run its DOS executable in Unicorn."""
from pathlib import Path
from struct import unpack_from, pack
from hashlib import sha256
from tempfile import TemporaryDirectory
import re
import shutil
import subprocess
from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_INTR, UC_HOOK_CODE, UC_HOOK_INSN
from unicorn.x86_const import (
    UC_X86_INS_OUT,
    UC_X86_REG_AX,
    UC_X86_REG_CS,
    UC_X86_REG_DL,
    UC_X86_REG_DS,
    UC_X86_REG_EFLAGS,
    UC_X86_REG_IP,
    UC_X86_REG_SI,
    UC_X86_REG_SP,
    UC_X86_REG_SS)

if not __debug__:
    raise SystemExit("Run with Python assertions enabled.")
beam = Path(__file__).resolve().parents[1] / "BEAM"
exe = beam / "BEAM.EXE"
with TemporaryDirectory() as tmp:
    for source in ("BEAM.ASM", "ART.INC", "MAPS.INC", "VIDEO.INC"):
        shutil.copyfile(beam / source, Path(tmp) / source)
    subprocess.run(["jwasm", "-0", "-mz", "-WX", "-q", "-Fl=BEAM.LST",
                   "-Fo=BEAM.EXE", "BEAM.ASM"], cwd=tmp, check=True)
    assert exe.read_bytes() == (Path(tmp) / "BEAM.EXE").read_bytes(), "EXE differs from JWasm build"
    listing_text = (Path(tmp) / "BEAM.LST").read_text(encoding="ascii", errors="replace")

# Load the MZ program and resolve label offsets from this exact build.
sym = {
    m[1]: int(
        m[2],
        16) for m in re.finditer(
            r'^(\w+) [ .]+(?:Byte|Word|L Near|P Near)(?:\[\d+\])? +([\dA-F]+)h? +(?:game|code)\b',
            listing_text,
        re.M)}
image = exe.read_bytes()
print('SHA256', sha256(image).hexdigest())
mz, last, pages, nrel, head, _, _, ss, sp, _, ip, cs, table = unpack_from('<13H', image)
assert mz == 0x5a4d and (pages - 1) * 512 + (last or 512) == len(image)
base = 0x1000
body = bytearray(image[head * 16:])
for i in range(nrel):
    off, seg = unpack_from('<HH', image, table + 4 * i)
    addr = seg * 16 + off
    body[addr:addr + 2] = pack('<H', unpack_from('<H', body, addr)[0] + base)
cpu = Uc(UC_ARCH_X86, UC_MODE_16)
cpu.mem_map(0, 0x100000)
cpu.mem_write(base * 16, bytes(body))
for r, v in [(UC_X86_REG_CS, cs + base), (UC_X86_REG_SS, ss + base), (UC_X86_REG_SP, sp)]:
    cpu.reg_write(r, v)
code = 16 * (cs + base)
# DOSBox supplies these ports and interrupts in normal play. Here we inject keys at INT 16h.
colors = []
modes = []


def port(u, p, size, val, user):
    assert p in (0x3c8, 0x3c9)
    if p == 0x3c9:
        colors.append(round(val * 255 / 63))


def bios(u, no, user):
    if no == 0x10:
        modes.append(u.reg_read(UC_X86_REG_AX))
    else:
        assert no in (0x16, 0x21)
        u.emu_stop()


cpu.hook_add(UC_HOOK_INTR, bios)
cpu.hook_add(UC_HOOK_INSN, port, None, 1, 0, UC_X86_INS_OUT)


def stop_at_draw(u, addr, size, user):
    if fast:
        u.emu_stop()


cpu.hook_add(UC_HOOK_CODE, stop_at_draw, begin=code + sym['redraw'], end=code + sym['redraw'])


def run(pos, end=0):
    global fast
    fast = bool(end)
    cpu.emu_start(code + pos, 0, count=1000000)
    assert cpu.reg_read(UC_X86_REG_SP) == sp
    if end:
        assert code + cpu.reg_read(UC_X86_REG_IP) == end, (cpu.reg_read(UC_X86_REG_IP), end - code)


run(ip)
ds = 16 * cpu.reg_read(UC_X86_REG_DS)
resume = cpu.reg_read(UC_X86_REG_IP)
assert resume == sym['waitKey'] + 4 and modes == [19] and len(colors) == 66
def get(k, n=1): return int.from_bytes(cpu.mem_read(ds + sym[k], n), 'little')


def key(ch):
    cpu.reg_write(UC_X86_REG_AX, ord(ch) if isinstance(ch, str) else ch)
    run(resume)
    if ch != 27:
        assert cpu.reg_read(UC_X86_REG_IP) == resume


def model(board, s):
    # A second algorithm uses (x,y) vectors instead of direction XOR.
    y, x = divmod(board.index('S'), 11)
    dx, dy = 1, 0
    path = bytearray(99)
    bits = {(1, 0): 1, (0, -1): 2, (-1, 0): 4, (0, 1): 8}
    trail = []
    for _ in range(252):
        path[y * 11 + x] |= bits[dx, dy]
        x += dx
        y += dy
        trail.append(y * 11 + x)
        tile = board[y * 11 + x]
        if tile in '#S':
            return False, path, tuple(trail)
        path[y * 11 + x] |= bits[-dx, -dy]
        if tile == 'T':
            return True, path, tuple(trail)
        if tile.isdigit():
            if s & (1 << int(tile)):
                dx, dy = dy, dx
            else:
                dx, dy = -dy, -dx
    raise AssertionError('unbounded ray')


assert get('modeFlag') == 1
key(' ')
assert get('modeFlag') == 1
key(13)
assert get('modeFlag') == 0 and get('stage') == 0
# Record the actual instruction addresses and registers on the first rotation.
trace = []


def record(u, addr, size, user):
    op = bytes(u.mem_read(addr, size))
    if op.startswith(b'\x8a\x84') or op in (b'\x80\xf2\x01', b'\xeb\x03', b'\xf9', b'\xc3'):
        trace.append((addr - code, op.hex(), u.reg_read(UC_X86_REG_SI),
                      u.reg_read(UC_X86_REG_DL), u.reg_read(UC_X86_REG_EFLAGS) & 1))


hook = cpu.hook_add(UC_HOOK_CODE, record, begin=code + sym['Trace'], end=code + sym['Analyze'] - 1)
key(' ')
cpu.hook_del(hook)
for ip, op, si, dl, cf in trace:
    print(f'IP={ip:04X}h  bytes={op:<8}  SI={si:2d}  DL={dl}  CF={cf}')
assert [(si, dl) for _, op, si, dl, _ in trace if op.startswith('8a84')] == [(v, 0)
                                                                             for v in range(68, 73)] + [(v, 1) for v in (61, 50, 39, 28)]
assert trace[-1][2:] == (28, 1, 1)
assert get('won') and get('moves') == 1
key('u')
assert get('state') == 1 and not get('won')
key('u')
key(13)
key('x')
assert not get('moves') and not get('stage')
key(' ')
key(13)
assert get('stage') == 1
key(0x4b00)
assert get('selected') == 1
key(0x4d00)
assert not get('selected')
key(9)
key(9)
assert not get('selected')
for _ in range(101):
    key(' ')
assert get('moves') == 99 and get('state') == 1
for _ in range(100):
    key('U')
assert get('moves') == 0 and get('state') == 0
key(' ')
key('H')
assert get('selected') == 1 and get('moves') == 1
key(' ')
key(' ')
assert get('moves') == 2
key('R')
assert not get('state') and not get('moves') and get('solved') == 3
key('4')
assert get('solved') == 3
key('r')
assert get('solved') == 3
key('1')
assert get('solved') == 3
# Match the 5 x 7 arrow bitmaps in VGA memory, including their direction.
for x, cols in [(224, [8, 28, 42, 8, 8]), (236, [8, 8, 42, 28, 8])]:
    for col, bits in enumerate(cols):
        pixels = [cpu.mem_read(0xa0000 + (123 + y) * 320 + x + col, 1)[0] for y in range(7)]
        assert pixels == [6 if bits & (1 << y) else 1 for y in range(7)]
print('PASS input, undo, reset, arrows, tab, enter, 99-turn cap, win lock')
# Check every orientation against the independent coordinate model.
# Replay both solutions by keystrokes on stages 5 through 7.
total = 0
for k in range(8):
    key(str(k + 1))
    n = get('mirrors')
    start = get('state')
    board = cpu.mem_read(ds + sym['board'], 99).decode()
    assert get('stage') == k and board.count('S') == board.count('T') == 1
    assert sorted(t for t in board if t.isdigit()) == list(map(str, range(n)))
    expected = [model(board, s) for s in range(1 << n)]
    goals = [s for s, (ok, _, _) in enumerate(expected) if ok]
    assert goals and goals == list(cpu.mem_read(ds + sym['answers'], get('answerCount', 2)))
    touched = {board[i] for _, _, trail in expected for i in trail if board[i].isdigit()}
    assert len(touched) == n
    paths = {}
    for goal in goals:
        trail = expected[goal][2]
        paths[trail] = min(paths.get(trail, 10), (start ^ goal).bit_count())
    costs = sorted(paths.values())
    assert costs == [[1], [2], [2], [3], [3, 5], [4, 6], [5, 7], [8]][k], (k, costs)
    if k == 7:
        assert len(goals) == 1
    print('Stage', k + 1, 'reachable', len(touched), 'winning layouts', len(goals), 'route costs', costs)
    saved = get('solved')
    for s, (ok, path, _) in enumerate(expected):
        cpu.mem_write(ds + sym['state'], bytes([s]))
        run(sym['changed'], code + sym['redraw'])
        assert get('won') == ok and cpu.mem_read(ds + sym['ray'], 99) == path
        best = min((s ^ goal).bit_count() for goal in goals)
        assert get('remaining') == best
        diff = get('bestDiff')
        assert s ^ diff in goals and diff.bit_count() == best
        if best:
            run(sym['giveHint'], code + sym['redraw'])
            assert diff & (1 << get('selected')) and get('state') == s
    cpu.mem_write(ds + sym['solved'], bytes([saved]))
    key(str(k + 1))
    steps = get('remaining')
    order = []
    for j in range(steps):
        key('h')
        order.append(get('selected'))
        key(' ')
        assert get('remaining') == steps - j - 1
    assert get('won') and get('moves') == steps
    if k == 4:
        assert order == [0, 4, 5] and get('state') == 13
    if k == 3:
        assert cpu.mem_read(ds + sym['ray'] + 47, 1)[0] == 15
    if len(paths) > 1:
        # Use only real key events to reach the alternative, more expensive path.
        route = max(paths, key=paths.get)
        target = min(
            (s for s in goals if expected[s][2] == route),
            key=lambda s: (
                s ^ start).bit_count())
        key(str(k + 1))
        for j in range(n):
            if (target ^ start) & (1 << j):
                key(' ')
            if get('won'):
                break
            if j + 1 < n:
                key(9)
        assert get('won') and get('moves') == max(costs) and get('state') == target
        assert cpu.mem_read(ds + sym['ray'], 99) == expected[target][1]
        if k == 4:
            assert target == 35 and get('selected') == 4
        print('PASS alternate path', k + 1, 'state', target, 'cost', get('moves'))
    print(
        'PASS stage',
        k + 1,
        'states',
        1 << n,
        'goals',
        goals,
        'start',
        start,
        'min',
        steps,
        'hint order',
        order)
    total += 1 << n
assert get('solved') == 255
key(13)
assert get('modeFlag') == 2 and get('solved') == 255
key('x')
assert get('modeFlag') == 2 and get('solved') == 255
# Both ways out of the finale start a new run. Selecting during play keeps progress.
for num in '12345678':
    key(num)
    assert get('modeFlag') == 0 and get('stage') == int(num) - 1 and get('solved') == 0
    # Restore the finale fixture for the next digit, then exercise the real replay.
    cpu.mem_write(ds + sym['solved'], bytes([255]))
    cpu.mem_write(ds + sym['modeFlag'], bytes([2]))
key('1')
assert get('modeFlag') == 0 and get('stage') == 0 and get('solved') == 0
key(' ')
key(13)
assert get('modeFlag') == 0 and get('stage') == 1 and get('solved') == 1
for k in range(1, 8):
    assert get('stage') == k
    for _ in range(get('remaining')):
        key('h')
        key(' ')
    assert get('won') and get('solved') == (1 << (k + 1)) - 1
    key(13)
assert get('modeFlag') == 2
key(13)
assert get('modeFlag') == 0 and get('stage') == 0 and get('solved') == 0
key('8')
for _ in range(8):
    key('h')
    key(' ')
key(13)
assert get('modeFlag') == 0 and get('stage') == 0 and get('solved') == 128
key(27)
assert modes == [19, 3] and cpu.reg_read(UC_X86_REG_AX) == 0x4c00
print('PASS', total, 'states, title, all linked, replay, wrap and exit')
