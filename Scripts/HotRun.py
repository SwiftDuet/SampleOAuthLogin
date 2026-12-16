#!/usr/bin/env python3
"""Runs Vite's development server and the application, built with its HotReloadable trait, which shows the pages from
that server: the pages update as it's edited, with Vite's hot module replacement. The server stops when the
application quits.
"""

import os
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

# The scripts work from the project's root, wherever they're started from.
root = Path(__file__).resolve().parent.parent
os.chdir(root)
source = Path("FrontendSource")
npm = shutil.which("npm")
if npm is None:
    sys.exit("npm isn't on the PATH: install Node.js, which has it.")

# The cassette is linked into the executable, so it must be there for the build to link, even though the
# windows show the server's pages: BuildFrontend.py, which also runs sd-cli generate, and sd-cli cassette pack make it.
for command in (
    [sys.executable, "Scripts/BuildFrontend.py"],
    [
        "swift", "run", "sd-cli", "cassette", "pack", "Sources/Frontend",
        "--output", "Sources/FrontendCassette/Main.cassette", "--c-source", "--name", "Main",
    ],  # fmt: skip
):
    if subprocess.run(command).returncode != 0:
        sys.exit(1)

server = subprocess.Popen([npm, "run", "dev", "--", "--clearScreen", "false"], cwd=source)
try:
    # The windows load their pages as soon as they open, so the server must answer first.
    for _ in range(100):
        try:
            urllib.request.urlopen("http://localhost:5173/user.html")
            break
        except OSError:
            time.sleep(0.1)
    else:
        sys.exit("Vite's development server didn't start.")
    # A build directory of its own, so that the trait doesn't make the everyday build start again.
    sys.exit(
        subprocess.run(
            ["swift", "run", "--traits", "HotReloadable", "--scratch-path", ".build/HotRun", "SampleOAuthLogin"]
        ).returncode
    )
finally:
    server.terminate()
