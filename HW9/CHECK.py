"""Check DOS output, vector restoration, and the real-mode interrupt frame."""
from pathlib import Path
import re
import struct

ROOT = Path(__file__).resolve().parent


def check_trace():
    trace = (ROOT / "TRACE.LOG").read_text(encoding="ascii")
    snapshots = {}
    for match in re.finditer(
        r"AX=([0-9A-F]{4})[^\n]* SP=([0-9A-F]{4})[^\n]*\n"
        r"[^\n]* SS=([0-9A-F]{4}) CS=([0-9A-F]{4}) IP=([0-9A-F]{4}) ([^\n]+)", trace
    ):
        ax, sp, ss, cs, ip = (int(word, 16) for word in match.groups()[:5])
        snapshots[ip] = (ax, sp, ss, cs, match[6].split())
    before, entry, iret, resumed, restored = (snapshots[ip] for ip in (0x24, 0x68, 0x6D, 0x25, 0x3A))
    assert [item[1] for item in (before, entry, iret, resumed, restored)] == [0x200, 0x1FA, 0x1FA, 0x200, 0x200]
    assert all(item[0] == 0x8000 for item in (before, entry, iret, resumed))
    assert before[2:4] == entry[2:4] == iret[2:4] == resumed[2:4]
    assert "OV" in before[4] and "OV" in resumed[4] and "NV" in iret[4]
    assert "EI" in before[4] and "DI" in entry[4] and "EI" in resumed[4]
    ivt_rows = re.findall(r"(?m)^0000:0010  ((?:[0-9A-F]{2} ){3}[0-9A-F]{2})", trace)
    assert len(ivt_rows) == 3 and ivt_rows[0] == ivt_rows[-1]
    assert struct.unpack("<HH", bytes.fromhex(ivt_rows[1])) == (0x68, entry[3])
    stack_row = re.search(rf"(?m)^{entry[2]:04X}:01F0\s+-\s+((?:[0-9A-F]{{2}} ){{5}}[0-9A-F]{{2}})", trace)
    assert stack_row, "Missing interrupt stack frame"
    return_ip, return_cs, flags = struct.unpack("<HHH", bytes.fromhex(stack_row[1]))
    assert (return_ip, return_cs) == (0x25, before[3])
    assert flags & 0x0800 and flags & 0x0200 and not flags & 1
    assert "Program terminated normally (0000)" in trace


def main():
    assert (ROOT / "DONE.TXT").read_text().strip() == "DONE", "DOS verification did not finish"
    expected = [
        "12 + 30 -> 42 (0x002A) CF=0 OF=0 INT4=0",
        "32767 + 1 -> -32768 (0x8000) CF=0 OF=1 INT4=1  signed overflow",
        "-32768 + -1 -> 32767 (0x7FFF) CF=1 OF=1 INT4=1  signed overflow",
        "-1 + 1 -> 0 (0x0000) CF=1 OF=0 INT4=0",
        "32766 + 1 -> 32767 (0x7FFF) CF=0 OF=0 INT4=0",
        "INT4 total: 2", "Vector 4 restored: yes",
    ]
    assert (ROOT / "DOSOUT.TXT").read_text(encoding="ascii").splitlines() == expected
    assert (ROOT / "PROBEOUT.TXT").read_text(encoding="ascii").strip() == (
        "PASS: INTO invoked ISR once and vector 4 was restored.")
    asm = (ROOT / "ASM.LOG").read_text(encoding="ascii")
    assert "0 Warning Errors" in asm and "0 Severe  Errors" in asm
    dis = (ROOT / "C_RAW.TXT").read_text(encoding="ascii")
    assert re.search(r"(?mi)^.*\badd\s+ax,.*\n[0-9a-f]+\s+CE\s+into\s*\n[0-9a-f]+\s+9C\s+pushf", dis)
    assert re.search(r"(?mi)^\w+\s+CF\s+iret\s*$", dis)
    assert not re.search(r"(?mi)^[0-9a-f]+\s+(?:[0-9a-f]{2}\s+)+j(?:n?o)\b", dis)
    check_trace()
    print("PASS: five 16-bit cases, ADD/INTO and IRET, restored vector, and DEBUG stack frame.")


if __name__ == "__main__":
    main()
