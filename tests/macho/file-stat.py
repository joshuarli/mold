#!/usr/bin/env python3
"""Prints the permission bits or the modification time of files.

mode prints each file's permission bits in octal, such as 755, and mtime
prints its modification time in whole seconds since the epoch, one line per
file.

Usage: file-stat.py mode|mtime FILE...
"""

import os
import sys

kind = sys.argv[1]
for path in sys.argv[2:]:
    st = os.stat(path)
    if kind == "mode":
        print(format(st.st_mode & 0o7777, "o"))
    elif kind == "mtime":
        print(int(st.st_mtime))
    else:
        sys.exit(f"unknown kind: {kind}")
