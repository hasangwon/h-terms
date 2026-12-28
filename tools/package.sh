#!/bin/zsh
# 빌드 결과에 이름 · 식별자 · 아이콘을 넣고 서명한다. 결과: dist/<이름>.app
#   package.sh           이 맥에서 쓸 앱
#   package.sh dev       개발용 빌드로 만든 앱
#   package.sh release   공개할 앱. 인증서에 든 이메일이 남지 않게 인증서 없이 서명한다
set -e
source ${0:A:h}/config.sh
[[ $1 == dev ]] && BUILD=$ROOT/build-dev && DIST=$ROOT/dist-dev
IN=$BUILD/Deployment/iTerm2.app
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
APP="$WORK/$APP_NAME.app"
ditto $IN $APP

PLIST=$APP/Contents/Info.plist
pb() { /usr/libexec/PlistBuddy -c "$1" $PLIST }
put() { pb "Set :$1 $3" 2>/dev/null || pb "Add :$1 $2 $3" }
put CFBundleIdentifier string $BUNDLE_ID
put CFBundleName string $APP_NAME
put CFBundleDisplayName string $APP_NAME
put CFBundleShortVersionString string $ITERM_VERSION
put CFBundleVersion string $ITERM_VERSION
put CFBundleIconFile string launcher
put ITDefaultSuite string $SUITE
# 새 iTerm2 버전은 확인만 한다. 설치를 막는 것은 ForkUpdatePolicy.swift 가 한다.
put SUEnableAutomaticChecks bool true
put SUAllowsAutomaticUpdates bool false
python3 -I $ROOT/tools/defaults.py $APP
pb "Delete :CFBundleIconName" 2>/dev/null || true
# 링크나 파일을 열 때 정식 iTerm 대신 나서지 않게 한다.
for key in CFBundleURLTypes CFBundleDocumentTypes NSServices UTExportedTypeDeclarations; do
  pb "Delete :$key" 2>/dev/null || true
done
cp $ROOT/assets/icon.icns $APP/Contents/Resources/launcher.icns
python3 -I $ROOT/tools/brand.py $APP $APP_NAME

# 디버그 정보에는 빌드한 맥의 사용자 폴더 경로가 남는다.
[[ $1 == release ]] && strip -S $APP/Contents/MacOS/iTerm2

# 안쪽부터 바깥쪽 순서로 서명한다. runtime 은 다른 프로그램이 앱 안에 코드를 끼워 넣지 못하게 막는다.
ENTITLEMENTS=$WORK/entitlements.plist
cp $ROOT/tools/entitlements.plist $ENTITLEMENTS
ID=$(security find-identity -v -p codesigning | awk '/Apple Development|Developer ID Application/{print $2; exit}')
if [[ $1 == release || -z $ID ]]; then
  ID=-
  # 인증서가 없으면 앱이 자기 프레임워크도 남의 것으로 보므로 불러오게 허용한다.
  /usr/libexec/PlistBuddy -c "Add :com.apple.security.cs.disable-library-validation bool true" $ENTITLEMENTS
fi
sign() { codesign --force --options runtime --sign $ID "$@" 2>&1 | grep -v 'replacing existing' || true }
xattr -cr $APP
find $APP/Contents -depth \( -name '*.framework' -o -name '*.xpc' -o -name '*.appex' -o -name '*.app' -o -name '*.dylib' \) -print0 |
  while IFS= read -r -d '' item; do sign "$item"; done
find $APP/Contents -type f -perm +111 -not -path '*/_CodeSignature/*' -print0 |
  while IFS= read -r -d '' item; do
    [[ $item == $APP/Contents/MacOS/iTerm2 || $item == */*.framework/* || $item == *.xpc/* || $item == *.appex/* || $item == *.app/Contents/*.app/* ]] && continue
    [[ $(file -b "$item") == Mach-O* ]] && sign "$item"
  done
sign --entitlements $ENTITLEMENTS $APP
codesign --verify --deep --strict $APP

mkdir -p $DIST
[[ -e "$DIST/$APP_NAME.app" ]] && mv "$DIST/$APP_NAME.app" "$WORK/previous.app"
mv $APP $DIST/
echo "완료: $DIST/$APP_NAME.app ($ITERM_VERSION)"
