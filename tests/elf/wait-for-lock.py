#!/usr/bin/env python3
"""Returns once no process holds an flock on a file.

mold holds an exclusive flock on a separate debug file while it writes the
file in the background.

Usage: wait-for-lock.py FILE
"""

import fcntl
import sys

with open(sys.argv[1], "rb") as f:
    fcntl.flock(f, fcntl.LOCK_EX)
