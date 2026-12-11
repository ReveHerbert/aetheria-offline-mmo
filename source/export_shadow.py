"""Package the playable game and its tracked project files for another PC."""
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[1]
CONTENTS = (
    "Aetheria.html", ".gitignore", "README.md", "PROJECT NOTES.md",
    "HANDOFF-SHADOW.md", "source", "tests", "Previews", "archive", "Art direction",
)


def export():
    # Read working files to preserve the built game's exact bytes on Windows.
    # The allowlist keeps local Git history, profiles, and work records out.
    entries = subprocess.check_output(
        ["git", "ls-files", "-z", "--", *CONTENTS], cwd=ROOT
    ).split(b"\0")
    names = [entry.decode("utf-8") for entry in entries if entry]
    required = {"Aetheria.html", "source/build.mjs", "source/realm3d.js",
                "source/vendor/three.min.js", "source/export_shadow.py"}
    if not required.issubset(names):
        raise RuntimeError("Run from the complete Git checkout after staging the release.")
    folder = ROOT / "work"
    folder.mkdir(exist_ok=True)
    with (ROOT / "Aetheria.html").open("rb") as game:
        digest = hashlib.file_digest(game, "sha256").hexdigest()
    destination = folder / ("Aetheria-Shadow-" + digest[:8] + ".zip")
    with tempfile.NamedTemporaryFile(dir=folder, suffix=".zip", delete=False) as tmp:
        pending = Path(tmp.name)
    try:
        with zipfile.ZipFile(pending, "w", zipfile.ZIP_DEFLATED, compresslevel=2) as archive:
            for name in names:
                archive.write(ROOT / name, name)
        with zipfile.ZipFile(pending) as archive:
            if archive.testzip() is not None or set(archive.namelist()) != set(names):
                raise RuntimeError("ZIP verification failed.")
            with archive.open("Aetheria.html") as game:
                if hashlib.file_digest(game, "sha256").hexdigest() != digest:
                    raise RuntimeError("The archived game differs from the release.")
        os.replace(pending, destination)
    finally:
        pending.unlink(missing_ok=True)
    print(f"{destination}\n{len(names)} files verified. Game SHA-256 {digest}")


if __name__ == "__main__":
    export()
