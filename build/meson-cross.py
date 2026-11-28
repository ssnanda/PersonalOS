#!/usr/bin/env python3
import pathlib
import sys

root, target, output = sys.argv[1:]
root = str(pathlib.Path(root).resolve())
def q(value):
    if any(c in value for c in ("'", "\\", "\n", "\r")):
        raise ValueError("unsupported path or target")
    return "'" + value + "'"
pathlib.Path(output).write_text(
    "[binaries]\n"
    f"c = [{q(target + '-gcc')}, {q('--sysroot=' + root)}]\n"
    f"cpp = [{q(target + '-g++')}, {q('--sysroot=' + root)}]\n"
    f"ar = {q(target + '-ar')}\n"
    f"strip = {q(target + '-strip')}\n"
    "pkg-config = 'pkg-config'\n"
    "[properties]\nneeds_exe_wrapper = true\n"
    f"sys_root = {q(root)}\n"
    f"pkg_config_libdir = [{q(root + '/usr/lib/pkgconfig')}, {q(root + '/usr/share/pkgconfig')}]\n"
    "[host_machine]\nsystem = 'linux'\ncpu_family = 'x86_64'\ncpu = 'x86_64'\nendian = 'little'\n"
)
