#!/usr/bin/env python3
"""Checks that an archive contains only what was reviewed for distribution.

Usage: check_archive.py wine|dxvk|source <archive.tar.gz>
       check_archive.py --selftest
"""
import io
import os
import re
import sys
import tarfile
import tempfile

# Never expected, wherever they are. The other rules would refuse most of them,
# this one gives a clear message.
FORBIDDEN = re.compile(
    r"moltenvk|freetype|gnutls|sdl2|gstreamer|d3dmetal|libd3dshared"
    r"|wine-mono|wine-gecko|\.dylib|\.framework", re.I)

ALLOWED = {
    "wine": re.compile(
        r"NOTICE|LICENSES/.+"
        r"|usr/local/bin/(wine|wineserver)"
        r"|usr/local/lib/wine/x86_64-unix/(wine|[a-z0-9_]+\.so)"
        r"|usr/local/lib/wine/(i386|x86_64)-windows/[^/]+"
        r"|usr/local/share/man/([^/]+/)?man1/(wine|wineserver)\.1"
        r"|usr/local/share/wine/(wine\.inf|nls/[^/]+\.nls|winmd/[^/]+\.winmd"
        r"|fonts/[^/]+\.(fon|ttf))"),
    "dxvk": re.compile(
        r"NOTICE|LICENSES/.+|setup_dxvk\.sh"
        r"|x(32|64)/(d3d10|d3d10_1|d3d10core|d3d11|dxgi)\.dll"),
    "source": re.compile(
        r"[^/]+|licences/.+|sources/VERSION|sources/(wine|dxvk)/.+"),
}
REQUIRED = {
    "wine": {"NOTICE", "LICENSES/wine/COPYING.LIB", "LICENSES/wine/LICENSE",
             "LICENSES/wine/notices-in-source-files.txt",
             "usr/local/bin/wine", "usr/local/bin/wineserver"},
    "dxvk": {"NOTICE", "LICENSES/dxvk/LICENSE", "x32/d3d11.dll", "x64/d3d11.dll"},
    "source": {"build_local.sh", "LICENSE.md", "sources/VERSION",
               "sources/wine/configure", "sources/wine/COPYING.LIB",
               "sources/dxvk/LICENSE"},
}
# Wine writes one of these after the DOS header of every DLL and program it builds
WINE_MARKERS = (b"Wine builtin DLL", b"Wine placeholder DLL")


def check(kind, path):
    top = os.path.basename(path).removesuffix(".tar.gz")
    errors, seen = [], set()
    with tarfile.open(path) as archive:
        for member in archive:
            if member.name != top and not member.name.startswith(top + "/"):
                errors.append(f"outside of {top}/: {member.name}")
                continue
            name = member.name[len(top) + 1:]
            if ".." in name.split("/"):
                errors.append(f"unsafe path: {name}")
                continue
            if member.isdir():
                continue
            if not member.isfile():
                errors.append(f"not a regular file: {name}")
                continue
            seen.add(name)
            if not ALLOWED[kind].fullmatch(name):
                errors.append(f"not in the reviewed list: {name}")
            elif kind != "source" and FORBIDDEN.search(name):
                errors.append(f"must not be distributed: {name}")
            elif "-windows/" in name:
                head = archive.extractfile(member).read(256)
                if not any(marker in head for marker in WINE_MARKERS):
                    errors.append(f"not built by Wine: {name}")
    errors += [f"missing: {name}" for name in sorted(REQUIRED[kind] - seen)]
    return errors, len(seen)


def selftest():
    dll = "usr/local/lib/wine/x86_64-windows/"
    good = {name: b"" for name in REQUIRED["wine"]}
    good[dll + "ntdll.dll"] = b"MZ" + bytes(62) + b"Wine builtin DLL"
    cases = [
        ({}, None),
        ({dll + "ntdll.dll": b"MZ" + bytes(200)}, "not built by Wine"),
        ({"usr/local/lib/libMoltenVK.dylib": b""}, "not in the reviewed list"),
        ({dll + "libd3dshared.dll": good[dll + "ntdll.dll"]}, "must not be distributed"),
        ({"NOTICE": None}, "missing: NOTICE"),
        ({"../outside/": b""}, "unsafe path"),
    ]
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "test.tar.gz")
        for change, expected in cases:
            with tarfile.open(path, "w:gz") as archive:
                for name, data in {**good, **change}.items():
                    if data is not None:
                        info = tarfile.TarInfo("test/" + name)
                        info.size = len(data)
                        if name.endswith("/"):
                            info.type = tarfile.DIRTYPE
                        archive.addfile(info, io.BytesIO(data))
            errors, _ = check("wine", path)
            if expected is None:
                assert not errors, errors
            else:
                assert len(errors) == 1 and expected in errors[0], (expected, errors)
    print("selftest ok")


def main():
    if sys.argv[1:] == ["--selftest"]:
        return selftest()
    if len(sys.argv) != 3 or sys.argv[1] not in ALLOWED:
        sys.exit(__doc__)
    errors, count = check(*sys.argv[1:])
    if errors:
        sys.exit("\n".join([f"{sys.argv[2]}:", *errors]))
    print(f"{sys.argv[2]}: {count} files, all in the reviewed list")


if __name__ == "__main__":
    main()
