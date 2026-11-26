"""Compare real DOS and C calendars to the Python Gregorian reference."""
import calendar
from pathlib import Path
import re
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
        "debug TRACE.EXE < STEPS.TXT > TRACE.LOG",
        "if errorlevel 1 goto fail",
        "debug CALENDAR.EXE < CALSTEPS.TXT > CALDEBUG.LOG",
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


def check_trace():
    log = (ROOT / "TRACE.LOG").read_text(encoding="ascii")
    states = re.findall(r"SP=([0-9A-F]{4})[^\n]*\n[^\n]*CS=([0-9A-F]{4}) IP=([0-9A-F]{4})", log)
    dumps = re.findall(r"(?m)^[0-9A-F]{4}:01F0\s+-\s+((?:[0-9A-F]{2} ){3}[0-9A-F]{2})", log)
    assert len(states) == len(dumps) == 9, (states, dumps)
    main = int(states[0][1], 16)
    other = main + 3
    expected_states = [(0x200, main, 0x00), (0x1FE, main, 0x15), (0x200, main, 0x03),
                       (0x1FC, other, 0x00), (0x200, main, 0x08), (0x1FE, main, 0x20),
                       (0x200, main, 0x0B), (0x1FC, other, 0x10), (0x200, main, 0x10)]
    assert [tuple(int(value, 16) for value in state) for state in states] == expected_states, states
    for i, return_ip, far in ((1, 3, False), (3, 8, True), (5, 0xB, False), (7, 0x10, True)):
        data = bytes.fromhex(dumps[i])
        if far:
            assert data == return_ip.to_bytes(2, "little") + main.to_bytes(2, "little"), data
        else:
            assert data[2:] == return_ip.to_bytes(2, "little"), data
    for offset, opcode, target in (("0000", "E81200", "0015"), ("0008", "E81500", "0020"),
                                   ("0003", "9A0000", f"{other:04X}:0000"),
                                   ("000B", "9A1000", f"{other:04X}:0010")):
        assert re.search(rf"{main:04X}:{offset} {opcode}[0-9A-F]*\s+CALL\s+{target}\b", log), offset
    calendar_log = (ROOT / "CALDEBUG.LOG").read_text(encoding="ascii")
    far_calls = re.findall(r"(?m)^(\w{4}):\w{4} 9A\w{8}\s+CALL\s+(\w{4}):\w{4}", calendar_log)
    assert len(far_calls) == 4 and all(caller != callee for caller, callee in far_calls)
    assert re.search(r"(?m)^\w{4}:0051 E8\w{4}\s+CALL\s+\w{4}$", calendar_log)


def check():
    assert (ROOT / "DONE.TXT").read_text().strip() == "DONE", "DOS tests did not finish"
    for module in ("MAIN", "INPUT", "CALC", "DISPLAY", "TRACEASM", "TARGETS"):
        log = (ROOT / f"{module}.LOG").read_text()
        assert "0 Warning Errors" in log and "0 Severe  Errors" in log, log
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
    check_trace()
    print("PASS: all 2400 months in DOS and C, invalid-input recovery, and all four CALL/RET traces.")


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("prepare", "check"):
        raise SystemExit("Usage: python CHECK.py prepare|check")
    {"prepare": prepare, "check": check}[sys.argv[1]]()
