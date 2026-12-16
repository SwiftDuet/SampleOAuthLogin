#!/usr/bin/env python3
"""Runs Vite's development server, with hot module replacement, and opens the page in the browser.

The server is at http://localhost:5173, with the pages developer.html, user.html and instance.html. Stop it with Ctrl+C. In the browser, the page has no application to talk to.
HotRun.py runs the server with the application, which shows the page instead of the browser.
"""

import os
import shutil
import subprocess
import sys
import threading
import webbrowser
from pathlib import Path

# The scripts work from the project's root, wherever they're started from.
root = Path(__file__).resolve().parent.parent
os.chdir(root)
source = Path("FrontendSource")
npm = shutil.which("npm")
if npm is None:
    sys.exit("npm isn't on the PATH: install Node.js, which has it.")

generate = ["swift", "run", "sd-cli", "generate", "Sources/SampleOAuthLogin", "-e", "ts", "-r", "."]
if subprocess.run(generate).returncode != 0:
    sys.exit(1)
if not (source / "node_modules").is_dir() and subprocess.run([npm, "ci"], cwd=source).returncode != 0:
    sys.exit(1)

threading.Timer(1.5, webbrowser.open, ["http://localhost:5173/user.html"]).start()
try:
    sys.exit(subprocess.run([npm, "run", "dev", "--", "--clearScreen", "false"], cwd=source).returncode)
except KeyboardInterrupt:
    pass
