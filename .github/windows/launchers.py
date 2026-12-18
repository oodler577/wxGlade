"""Give the two distlib launcher stubs the original icon before make_exe appends its ZIP."""
import runpy
import struct
import sys
from pathlib import Path

import win32api

tools = Path(sys.argv[1]).resolve()
ico = Path("icons/wxglade128.ico").read_bytes()
count = struct.unpack_from("<H", ico, 4)[0]
for stub in ("w64.exe", "t64.exe"):
    path = tools / "pip/_vendor/distlib" / stub
    handle = win32api.BeginUpdateResource(str(path), False)
    group = bytearray(ico[:6])
    for i in range(count):
        start = 6 + i * 16
        size, offset = struct.unpack_from("<II", ico, start + 8)
        group.extend(ico[start:start + 12] + struct.pack("<H", i + 1))
        win32api.UpdateResource(handle, 3, i + 1, ico[offset:offset + size])
    win32api.UpdateResource(handle, 14, 1, bytes(group))
    win32api.EndUpdateResource(handle, False)

sys.path.insert(0, str(tools))
runpy.run_path("install/make_exe.py", run_name="__main__")
