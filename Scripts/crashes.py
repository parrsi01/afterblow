#!/usr/bin/env python3
"""Prints what the newest crash reports of the game say, for a log that nobody can click in.

    Scripts/crashes.py [name of the app]
"""
import glob
import json
import os
import sys

name = sys.argv[1] if len(sys.argv) > 1 else "Afterblow"
reports = sorted(glob.glob(os.path.expanduser(f"~/Library/Logs/DiagnosticReports/**/{name}*.ips"), recursive=True))
print(f"{len(reports)} crash reports")
for path in reports[-4:]:
    print("==", os.path.basename(path))
    try:
        # One line about the report, and then the report.
        with open(path) as file:
            file.readline()
            report = json.loads(file.read())
    except (OSError, ValueError) as problem:
        print("cannot be read:", problem)
        continue
    for key in ("exception", "termination", "asi"):
        if key in report:
            print(f"{key}: {json.dumps(report[key])[:600]}")
    images = report.get("usedImages", [])
    for thread in report.get("threads", []):
        if not thread.get("triggered"):
            continue
        for frame in thread.get("frames", [])[:24]:
            index = frame.get("imageIndex", -1)
            image = images[index].get("name", "?") if 0 <= index < len(images) else "?"
            print("   ", image, frame.get("symbol", hex(frame.get("imageOffset", 0))), frame.get("sourceFile", ""), frame.get("sourceLine", ""))
