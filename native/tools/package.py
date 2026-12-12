"""Create and verify the portable Windows download from an exported game."""
from pathlib import Path
import hashlib
import os
import tempfile
import zipfile

root = Path(__file__).resolve().parents[2]
files = {name: root/"Windows"/name for name in (
    "Aetheria.exe", "Aetheria.pck", "Play Portable.cmd", "Play OpenGL.cmd", "PLAY.txt",
    "Godot-LICENSE.txt", "Godot-COPYRIGHT.txt")}
files["licenses/Hardware-Ray-Tracing.txt"] = root/"native/addons/True_Ray_Tracing/LICENSE.txt"
for name in ("cinzel.txt", "sourcesans3.txt"):
    files["licenses/"+name] = root/"native/art"/name
work = root/"work"
work.mkdir(exist_ok=True)
with tempfile.NamedTemporaryFile(dir=work, suffix=".zip", delete=False) as temp:
    pending = Path(temp.name)
try:
    with zipfile.ZipFile(pending, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        for name, file in files.items():
            archive.write(file, name)
    with zipfile.ZipFile(pending) as archive:
        assert archive.testzip() is None
        for name, file in files.items():
            with file.open("rb") as local, archive.open(name) as packed:
                assert hashlib.file_digest(local,"sha256").digest() == hashlib.file_digest(packed,"sha256").digest()
    final = root/"Aetheria-Windows-x64.zip"
    os.replace(pending, final)
    with final.open("rb") as file:
        print(final.name, final.stat().st_size, hashlib.file_digest(file,"sha256").hexdigest())
finally:
    pending.unlink(missing_ok=True)
