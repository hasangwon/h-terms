#!/usr/bin/env python3
"""앱 이름이 드러나는 문구를 바꾼다: brand.py <앱 경로> <이름>

메뉴, 종료 창, 권한 요청 창만 다룬다. 기능 설명과 라이선스의 iTerm2 표기는 원본 출처이므로 그대로 둔다.
"""
import pathlib
import plistlib
import sys

ORIGINAL = "iTerm2"
# Localizable.strings 에서 앱 자신을 가리키는 문구
LOCALIZABLE_KEYS = {
    "GeneralPrefs.RestartRequired",
    "InstanceLock.Heading",
    "PseudoTerminal.RestartToEnableFeature",
    "QuitAlert.SessionsRestored",
    "QuitAlert.Title",
    "StatusMenu.QuitiTerm2",
}


def rewrite(path, change):
    raw = path.read_bytes()
    if raw.startswith((b"\xff\xfe", b"\xfe\xff")):  # 선언은 UTF-8 인데 실제로는 UTF-16 인 문구 파일
        raw = raw.decode("utf-16").encode("utf-8")
    before = plistlib.loads(raw)
    after = change(before)
    if after != before:
        binary = raw.startswith(b"bplist")
        path.write_bytes(plistlib.dumps(after, fmt=plistlib.FMT_BINARY if binary else plistlib.FMT_XML))


def renamed(name, keys=None):
    def change(strings):
        return {
            key: value.replace(ORIGINAL, name)
            if isinstance(value, str) and (keys is None or key in keys) else value
            for key, value in strings.items()
        }
    return change


def main(app, name):
    contents = pathlib.Path(app) / "Contents"

    def info(plist):
        usage = {key for key in plist if key.endswith("UsageDescription")}
        return renamed(name, usage)(plist)

    rewrite(contents / "Info.plist", info)
    for folder in (contents / "Resources").glob("*.lproj"):
        for file, change in (
            ("InfoPlist.strings", lambda s: {**renamed(name)(s), "CFBundleName": name, "CFBundleDisplayName": name}),
            ("MainMenu.strings", renamed(name)),
            ("Localizable.strings", renamed(name, LOCALIZABLE_KEYS)),
        ):
            if (folder / file).exists():
                rewrite(folder / file, change)


main(*sys.argv[1:])
