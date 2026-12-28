#!/usr/bin/env python3
"""화면에 나오는 iTerm2 라는 이름을 앱 이름으로 바꾼다: brand.py <앱 경로> <이름> <iTerm2 소스 경로>

경로, 환경 변수 값, 별도 앱인 iTerm2 Buddy, 출처를 밝히는 문구는 그대로 둔다.
영어는 번역 파일이 없고 소스에 바로 적혀 있으므로, 소스에서 찾아 바꾼 문구를 번역 파일로 넣는다.
"""
import pathlib
import plistlib
import re
import subprocess
import sys
import tempfile

ORIGINAL = re.compile(r"(?<![/=\w.])iTerm2(?![/\w]|\.app| Buddy)", re.ASCII)  # 한글 조사는 이름의 일부가 아니다
# 출처와 후원처럼 iTerm2 자체를 말하는 문구
ABOUT_UPSTREAM = ("About.", "AboutWindow.", "Donate.", "BackupUpdate.", "Launcher.")
STRING = r'"((?:[^"\\]|\\.)*)"'
OBJC_DEFAULT = re.compile(
    r'NSLocalizedStringWithDefaultValue\(\s*@"([^"]+)"\s*,\s*nil\s*,\s*\[NSBundle mainBundle\]\s*,\s*((?:@' + STRING + r"\s*)+)")
SWIFT_DEFAULT = re.compile(r'String\(\s*localized:\s*"([^"]+)"\s*,\s*defaultValue:\s*' + STRING)
SPECIFIER = re.compile(r"%(?:(\d+)\$)?(@|l{0,2}[dux]|\.?\d*l?f)")


def read(path):
    raw = path.read_bytes()
    if raw.startswith((b"\xff\xfe", b"\xfe\xff")):  # 선언은 UTF-8 인데 실제로는 UTF-16 인 문구 파일
        raw = raw.decode("utf-16").encode("utf-8")
    return plistlib.loads(raw), raw.startswith(b"bplist")


def write(path, strings, binary=True):
    path.write_bytes(plistlib.dumps(strings, fmt=plistlib.FMT_BINARY if binary else plistlib.FMT_XML))


def renamed(strings, name):
    return {
        key: ORIGINAL.sub(name, value) if isinstance(value, str) and not key.startswith(ABOUT_UPSTREAM) else value
        for key, value in strings.items()
    }


def rewrite(path, name, extra=None):
    before, binary = read(path)
    after = {**renamed(before, name), **(extra or {})}
    if after != before:
        write(path, after, binary)


def unescaped(text):
    simple = {"n": "\n", "t": "\t", "r": "\r"}
    text = re.sub(r"\\u\{([0-9a-fA-F]+)\}|\\u([0-9a-fA-F]{4})", lambda m: chr(int(m[1] or m[2], 16)), text)
    return re.sub(r"\\(.)", lambda m: simple.get(m[1], m[1]), text)


def with_specifiers(text, translated):
    """Swift 의 \\(값) 을 번역문에 쓰인 %@ 같은 자리 표시로 바꾼다. 맞출 수 없으면 None."""
    pieces, values, start = [], 0, 0
    while (at := text.find("\\(", start)) >= 0:
        depth, end = 1, at + 2
        while depth:
            if end == len(text):  # 값 안에 따옴표가 있어 문구가 중간에서 끊겼다
                return None
            depth += {"(": 1, ")": -1}.get(text[end], 0)
            end += 1
        pieces.append(text[start:at])
        values += 1
        start = end
    found = {int(m[1] or i): m[2] for i, m in enumerate(SPECIFIER.finditer(translated), 1)}
    if values != len(found) or sorted(found) != list(range(1, values + 1)):
        return None
    result = "".join(f"{unescaped(piece)}%{i}${found[i]}" for i, piece in enumerate(pieces, 1))
    return result + unescaped(text[start:])


def english_defaults(source, translated):
    """소스에 적힌 영어 문구 가운데 iTerm2 가 들어간 것"""
    strings = {}
    for path in (source / "sources").rglob("*"):
        if path.suffix not in (".m", ".mm", ".swift"):
            continue
        code = path.read_text(errors="replace")
        if "iTerm2" not in code:
            continue
        for match in OBJC_DEFAULT.finditer(code):
            strings[match[1]] = "".join(unescaped(part) for part in re.findall("@" + STRING, match[2]))
        for match in SWIFT_DEFAULT.finditer(code):
            text = with_specifiers(match[2], translated.get(match[1], ""))
            if text is not None:
                strings[match[1]] = text
    return {key: value for key, value in strings.items() if key in translated and "iTerm2" in value}


def english_nibs(source):
    """화면 파일(xib)에 적힌 영어 문구 가운데 iTerm2 가 들어간 것"""
    for xib in (source / "sources").rglob("Base.lproj/*.xib"):
        if "iTerm2" not in xib.read_text():
            continue
        with tempfile.NamedTemporaryFile(suffix=".strings") as file:
            subprocess.run(["ibtool", "--generate-strings-file", file.name, xib], check=True, capture_output=True)
            text = pathlib.Path(file.name).read_text(encoding="utf-16")
        pairs = re.findall(r"^" + STRING + r" = " + STRING + r";$", text, re.M)
        strings = {key: unescaped(value) for key, value in pairs if "iTerm2" in value}
        if strings:
            yield xib.stem, strings


def main(app, name, source):
    contents = pathlib.Path(app) / "Contents"
    source = pathlib.Path(source)
    resources = contents / "Resources"

    info, binary = read(contents / "Info.plist")
    usage = {key: value for key, value in info.items() if key.endswith("UsageDescription")}
    write(contents / "Info.plist", {**info, **renamed(usage, name)}, binary)

    # 언어별 앱 정보는 Info.plist 보다 우선한다.
    shown = {key: info[key] for key in ("CFBundleName", "CFBundleDisplayName", "NSHumanReadableCopyright")}
    for path in resources.glob("*.lproj/*.strings"):
        rewrite(path, name, shown if path.stem == "InfoPlist" else None)

    translated, _ = read(resources / "ko.lproj" / "Localizable.strings")
    english = {"Localizable": english_defaults(source, translated), **dict(english_nibs(source))}
    for folder in resources.glob("en*.lproj"):
        for table, strings in english.items():
            path = folder / f"{table}.strings"
            existing = read(path)[0] if path.exists() else {}
            write(path, {**renamed(strings, name), **existing})


main(*sys.argv[1:])
