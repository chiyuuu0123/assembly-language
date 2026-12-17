"""Verify both printed tables and the actual 336-byte DOS table segment."""
from pathlib import Path
import re
import struct
import subprocess

ROOT = Path(__file__).resolve().parent
INCOMES = (16, 22, 382, 1356, 2390, 8000, 16000, 24486, 50065, 97479, 140417,
           197514, 345980, 590827, 803530, 1183000, 1843000, 2759000, 3753000, 4649000, 5937000)
EMPLOYEES = (3, 7, 9, 13, 28, 38, 130, 220, 476, 778, 1001, 1442, 2258, 2793, 4037,
             5635, 8226, 11542, 14430, 15257, 17800)


def check_dump(rows):
    log = (ROOT / "TABLE.LOG").read_text(encoding="ascii")
    regs = re.search(r"ES=([0-9A-F]{4})[^\n]+ IP=000D\b", log)
    assert regs, "DEBUG did not stop after BuildTable"
    segment = regs[1]
    actual = bytearray()
    hex_row = r"((?:[0-9A-F]{2} ){7}[0-9A-F]{2}-(?:[0-9A-F]{2} ){7}[0-9A-F]{2})"
    for record in re.finditer(rf"(?m)^{segment}:([0-9A-F]{{4}})  {hex_row} ", log):
        assert int(record[1], 16) == len(actual), record[0]
        data = bytes.fromhex(record[2].replace("-", " "))
        assert len(data) == 16, record[0]
        actual.extend(data)
    expected = b"".join(struct.pack("<4sxIxHxHx", str(year).encode("ascii"), income,
                                   employees, average) for year, income, employees, average in rows)
    expected = bytearray(expected)
    for i in range(0, len(expected), 16):
        for offset in (4, 9, 12, 15):
            expected[i + offset] = ord(" ")
    assert len(actual) == len(expected) == 336
    assert actual == expected, "Unexpected record bytes in ES"


def main():
    assert (ROOT / "DONE.TXT").read_text().strip() == "DONE", "DOS verification did not finish"
    for module in ("MAIN", "DATA", "RECORDS", "DIVIDE", "DISPLAY", "DIVTEST"):
        log = (ROOT / f"{module}.LOG").read_text(encoding="ascii")
        assert "0 Warning Errors" in log and "0 Severe  Errors" in log, module
    assert len(INCOMES) == len(EMPLOYEES) == 21
    rows = [(year, total, count, total // count)
            for year, total, count in zip(range(1975, 1996), INCOMES, EMPLOYEES)]
    expected = "".join(f"{year:<12}{total:<12}{count:<12}{average}\r\n"
                       for year, total, count, average in rows).encode("ascii")
    assert (ROOT / "DOSOUT.TXT").read_bytes() == expected
    result = subprocess.run([str(ROOT / "WAGE_C.EXE")], capture_output=True, check=True, timeout=5)
    assert not result.stderr and result.stdout == expected
    (ROOT / "COUT.TXT").write_bytes(result.stdout)
    check_dump(rows)
    assert (ROOT / "DIVOUT.TXT").read_bytes() == (
        b"4294967295\r\nPASS: division and table boundary cases\r\n")
    print("PASS: 21 DOS/C rows, 336 table bytes, and division boundaries.")


if __name__ == "__main__":
    main()
