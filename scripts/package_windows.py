"""Assemble and verify a portable Windows ZIP from a Godot export."""
import argparse
import hashlib
from pathlib import Path
import struct
from zipfile import ZipFile, ZIP_DEFLATED

parser = argparse.ArgumentParser()
parser.add_argument("arch", choices=["x64", "ARM64"])
arch = parser.parse_args().arch
base = Path(__file__).resolve().parents[1]
source = base / "build/windows" / arch
exe = source / "BorrowedShadows.exe"
data = source / "BorrowedShadows.pck"
with exe.open("rb") as stream:
    stream.seek(60)
    stream.seek(int.from_bytes(stream.read(4), "little"))
    signature, machine = struct.unpack("<4sH", stream.read(6))
    if signature != b"PE\0\0" or machine != {"x64": 0x8664, "ARM64": 0xAA64}[arch]:
        raise ValueError("Wrong executable architecture")
with data.open("rb") as stream:
    if stream.read(4) != b"GDPC" or data.stat().st_size < 10_000_000:
        raise ValueError("Missing or incomplete game data")

instructions = f"""借影 · Windows {arch}

请先把整个 ZIP 解压到一个新文件夹，再双击 BorrowedShadows.exe。
请把 BorrowedShadows.pck 与程序放在一起。无需安装 Godot、Blender 或 Python。
首页选择关卡，点右下角进入游戏。按 Esc 打开玩法说明和设置。
存档和偏好保存在 %APPDATA%\\BorrowedShadows。

如遇图形初始化问题，可在解压文件夹的终端运行兼容模式
.\\BorrowedShadows.exe --rendering-method gl_compatibility --rendering-driver opengl3

这是未签名的试玩版本。
"""
archive = base / "build" / f"BorrowedShadows-Windows-{arch}.zip"
with ZipFile(archive,"w",compression=ZIP_DEFLATED,compresslevel=6) as z:
    for file in [exe, data]:
        z.write(file, file.name)
    z.writestr("README.txt", instructions.replace("\n","\r\n").encode("utf-8-sig"))
    for file in sorted((base / "game/fonts").glob("*-OFL.txt")):
        z.write(file, "licenses/" + file.name)
    for name in ["Godot-LICENSE.txt","Godot-COPYRIGHT.txt"]:
        z.write(base / "checks/windows" / name, "licenses/" + name)
with ZipFile(archive) as z:
    if z.testzip():
        raise ValueError("Invalid ZIP checksum")
print(archive.name, hashlib.sha256(archive.read_bytes()).hexdigest())
