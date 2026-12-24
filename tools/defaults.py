#!/usr/bin/env python3
"""처음 켰을 때의 기본값(defaults.json)을 앱에 넣는다: defaults.py <앱 경로>

app 은 앱 설정, profile 은 새로 만드는 프로파일의 값이다. 사용자가 설정에서 바꾸면 그 값이 우선한다.
"""
import json
import pathlib
import plistlib
import sys

contents = pathlib.Path(sys.argv[1]) / "Contents"
defaults = json.loads(pathlib.Path(__file__).with_name("defaults.json").read_text())

info = contents / "Info.plist"
plist = plistlib.loads(info.read_bytes())
plist["ITDefaultPreferences"] = defaults["app"]
info.write_bytes(plistlib.dumps(plist))

bookmark = contents / "Resources" / "DefaultBookmark.plist"
plist = plistlib.loads(bookmark.read_bytes())
plist.update(defaults["profile"])
bookmark.write_bytes(plistlib.dumps(plist))
