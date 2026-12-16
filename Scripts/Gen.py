#!/usr/bin/env python3
"""Runs sd-cli generate once, which generates the TypeScript of the windows from their Swift declarations."""

import os
import subprocess
import sys
from pathlib import Path

# The scripts work from the project's root, wherever they're started from.
root = Path(__file__).resolve().parent.parent
os.chdir(root)

generate = ["swift", "run", "sd-cli", "generate", "Sources/SampleOAuthLogin", "-e", "ts", "-r", "."]
sys.exit(subprocess.run(generate).returncode)
