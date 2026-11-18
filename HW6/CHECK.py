"""Compare real DOS and C calendars to the Python Gregorian reference."""
import calendar
from pathlib import Path
import re
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
TESTS = ROOT / "TESTS"
MONTHS = [(year, month) for year in range(1900, 2100) for month in range(1, 13)]
SAMPLE = (2026, 11)
INVALID = ("1899", "2100", "year", "", "2026", "0", "13", " 11", "11x", "11")


def case_name(year, month):
    return f"{year}{month:02}"


def prepare():
    TESTS.mkdir(exist_ok=True)
    (ROOT / "DONE.TXT").unlink(missing_ok=True)
    (TESTS / "RANGE.OBJ").unlink(missing_ok=True)
    for path in TESTS.glob("*.OUT"):
        path.unlink()
    commands = ["@echo off"]
    for year, month in MONTHS:
        name = case_name(year, month)
        (TESTS / f"{name}.IN").write_bytes(f"{year}\r{month}\r".encode("ascii"))
        commands.extend([
            f"CALENDAR < TESTS\\{name}.IN > TESTS\\{name}.OUT",
            "if errorlevel 1 goto fail",
        ])
    (TESTS / "INVALID.IN").write_bytes(("\r".join(INVALID) + "\r").encode("ascii"))
    commands.extend([
        "CALENDAR < TESTS\\INVALID.IN > TESTS\\INVALID.OUT",
        "if errorlevel 1 goto fail",
        "masm RANGE.ASM,TESTS\\RANGE.OBJ; > RANGE.LOG",
        "if not errorlevel 1 goto fail",
        "debug CALENDAR.EXE < STEPS.TXT > DEBUG.LOG",
        "if errorlevel 1 goto fail",
        "echo DONE > DONE.TXT",
        "exit",
        ":fail",
        "echo FAILED > DONE.TXT",
        "exit",
    ])
    (ROOT / "RUNTEST.BAT").write_bytes(("\r\n".join(commands) + "\r\n").encode("ascii"))


def expected(year, month):
    weeks = calendar.Calendar(calendar.SUNDAY).monthdayscalendar(year, month)
    lines = [f"{year}  {calendar.month_name[month]}", "Su Mo Tu We Th Fr Sa"]
    lines.extend(" ".join(f"{day:2}" if day else "  " for day in week).rstrip() for week in weeks)
    return "\n".join(lines) + "\n"


def grid(output):
    text = output.decode("ascii").replace("\r", "")
    match = re.search(r"(?m)^\d{4}  [A-Za-z]+\nSu Mo Tu We Th Fr Sa\n", text)
    assert match, repr(text)
    return text[match.start():]


def run_c(text):
    process = subprocess.run([str(ROOT / "CAL_C.EXE")], input=text.encode("ascii"),
                             capture_output=True, check=True, timeout=5)
    assert not process.stderr, process.stderr
    return process.stdout


def check_encodings():
    # Check the final MZ image, including relocated far pointer fields.
    exe = (ROOT / "CALENDAR.EXE").read_bytes()
    magic, _, _, count, header, _, _, _, _, _, ip, cs, table, _ = struct.unpack_from("<14H", exe)
    assert magic == 0x5A4D and ip == 0
    image = exe[16 * header:]
    main = image[16 * cs:]
    relocations = {struct.unpack_from("<HH", exe, table + 4 * i) for i in range(count)}
    records = [(0x000E, 3, "near CALL ReadNumber"), (0x0011, 2, "short JNC YearOK"),
               (0x0013, 3, "near JMP RetryYear"), (0x0035, 5, "far CALL FirstWeekday"),
               (0x0050, 5, "far JMP CalendarExit"), (0x00DE, 2, "short JMP NameChar")]
    assert main[0x000E] == 0xE8 and main[0x0011:0x0016] == bytes.fromhex("73 03 E9 45 01")
    assert main[0x00DE:0x00E0] == bytes.fromhex("EB EE")
    far_call, far_jump = main[0x0035:0x003A], main[0x0050:0x0055]
    assert far_call[:3] == bytes.fromhex("9A 26 00") and far_jump[:3] == bytes.fromhex("EA 82 00")
    cal = int.from_bytes(far_call[3:], "little")
    assert cal != cs and far_jump[3:] == far_call[3:]
    assert {(0x0038, cs), (0x0053, cs)} <= relocations
    assert image[16 * cal + 0x0081] == 0xCB
    lines = [f"MainCode={cs:04X}h and CalCode={cal:04X}h relative to MZ load segment.", ""]
    for offset, size, label in records:
        encoded = main[offset:offset + size].hex(" ").upper()
        lines.append(f"MainCode:{offset:04X}  {encoded:14s} {label}")
    lines.extend(["CalCode:0081   CB             RETF",
                  f"MZ relocation entries for the far segment words: {cs:04X}:0038 and {cs:04X}:0053."])
    (ROOT / "ENCODE.TXT").write_text("\n".join(lines) + "\n", encoding="ascii")


def check():
    assert (ROOT / "DONE.TXT").read_text().strip() == "DONE", "DOS tests did not finish"
    log = (ROOT / "ASM.LOG").read_text()
    assert "0 Warning Errors" in log and "0 Severe  Errors" in log, log
    assert "jump out of range" in (ROOT / "RANGE.LOG").read_text().lower()
    for year, month in MONTHS:
        reference = expected(year, month)
        dos = (TESTS / f"{case_name(year, month)}.OUT").read_bytes()
        c = run_c(f"{year}\n{month}\n")
        assert grid(dos) == reference, (year, month, dos)
        assert grid(c) == reference, (year, month, c)
        if (year, month) == SAMPLE:
            for filename, output in (("DOSSAMP.TXT", dos), ("CSAMP.TXT", c)):
                lines = output.decode("ascii").replace("\r", "").splitlines()
                normalized = "\r\n".join(line.rstrip() for line in lines) + "\r\n"
                (ROOT / filename).write_bytes(normalized.encode("ascii"))
    dos = (TESTS / "INVALID.OUT").read_bytes()
    c = run_c("\n".join(INVALID) + "\n")
    for output in (dos, c):
        assert output.count(b"Invalid year.") == output.count(b"Invalid month.") == 4
        assert grid(output) == expected(*SAMPLE)
    check_encodings()
    assert "CALL" in (ROOT / "DEBUG.LOG").read_text(encoding="ascii")
    print("PASS: all 2400 months in DOS and C, invalid-input recovery and short-branch range reproduction.")


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("prepare", "check"):
        raise SystemExit("Usage: python CHECK.py prepare|check")
    {"prepare": prepare, "check": check}[sys.argv[1]]()
