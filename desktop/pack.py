# SPDX-License-Identifier: LicenseRef-Zettel-NonCommercial-1.0
"""Run at repository root with the target platform's Python."""
import importlib.metadata
import os
from pathlib import Path
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
os.chdir(root)
win = sys.platform == "win32"
args = [sys.executable, "-m", "PyInstaller", "--noconfirm", "--onedir", "--windowed",
        "--name", "Zettel", "--add-data", "SpaceGrotesk.ttf:.",
        "--add-data", "desktop/Helmet.png:desktop"]
if win:
    args.extend(["--icon", "desktop/Helmet.png"])
else:
    args.extend(["--collect-submodules", "Xlib"])
subprocess.run(args + ["desktop/zettel.py"], check=True)
out = root/"dist"/"Zettel"
for name in ["LICENSE","OFL.txt","desktop/NOTICE.md"]:
    shutil.copy2(name,out)
licenses = out/"licenses"
shutil.copytree("desktop/licenses",licenses,dirs_exist_ok=True)
for package in ["six", "shiboken6", "PySide6-Essentials", "python-xlib"]:
    try:
        dist = importlib.metadata.distribution(package)
    except importlib.metadata.PackageNotFoundError:
        continue
    for f in dist.files or []:
        if f.name.upper().startswith(("COPYING","LICENSE")):
            shutil.copy2(dist.locate_file(f),licenses/(package+"-"+f.name))
license_path = Path(sys.base_prefix)/("LICENSE.txt" if win else
    "lib/python%d.%d/LICENSE.txt" % sys.version_info[:2])
if license_path.exists():
    shutil.copy2(license_path,licenses/"Python.txt")
exe = out / ("Zettel.exe" if win else "Zettel")
subprocess.run([str(exe),"--self-test"],check=True,timeout=60,
               env=dict(os.environ,QT_QPA_PLATFORM="offscreen"))
if win:
    shutil.make_archive("dist/Zettel-Windows-x64","zip","dist","Zettel")
else:
    subprocess.run(["tar","-czf","dist/Zettel-Linux-x86_64.tar.gz","-C","dist","Zettel"],check=True)
