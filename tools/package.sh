#!/bin/zsh
# 빌드 결과에 이름 · 식별자 · 아이콘을 넣고 서명한다. 결과: dist/<이름>.app
#   package.sh           이 맥에서 쓸 앱
#   package.sh dev       개발용 빌드로 만든 앱
#   package.sh release   공개할 앱. keys.sh 가 만든 이름만 있는 인증서로 서명한다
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
put CFBundleShortVersionString string $APP_VERSION
# 업데이트할 때 새것인지 비교하는 번호. iTerm2 버전 뒤에 커밋 수를 붙여 늘 커지게 한다.
put CFBundleVersion string $ITERM_VERSION.$(git -C $ROOT rev-list --count HEAD)
put NSHumanReadableCopyright string "© $(date +%Y) $DEVELOPER. GPL"
put ITForkUpstreamVersion string $ITERM_VERSION
put ITForkDeveloper string $DEVELOPER
put ITForkRepositoryURL string https://github.com/$REPO
put ITForkCommit string $(git -C $ROOT rev-parse --short HEAD)
put CFBundleIconFile string launcher
put ITDefaultSuite string $SUITE
# 업데이트는 이 레포의 Releases 에서 받는다. appcast.xml 은 release.sh 가 만든다.
for key in SUFeedURL SUFeedURLForFinal SUFeedURLForTesting; do
  put $key string https://github.com/$REPO/releases/latest/download/appcast.xml
done
put SUPublicEDKey string $UPDATE_KEY
put SUEnableAutomaticChecks bool true
python3 -I $ROOT/tools/defaults.py $APP
pb "Delete :CFBundleIconName" 2>/dev/null || true
# 링크나 파일을 열 때 정식 iTerm 대신 나서지 않게 한다.
for key in CFBundleURLTypes CFBundleDocumentTypes NSServices UTExportedTypeDeclarations; do
  pb "Delete :$key" 2>/dev/null || true
done
cp $ROOT/assets/icon.icns $APP/Contents/Resources/launcher.icns
python3 -I $ROOT/tools/brand.py $APP $APP_NAME $SRC

# 디버그 정보에는 빌드한 맥의 사용자 폴더 경로가 남는다.
[[ $1 == release ]] && strip -S $APP/Contents/MacOS/iTerm2

# 실행 파일을 먼저, 그것을 담은 묶음을 나중에 서명한다. runtime 은 다른 프로그램이 앱 안에 코드를 끼워 넣지 못하게 막는다.
ENTITLEMENTS=$WORK/entitlements.plist
cp $ROOT/tools/entitlements.plist $ENTITLEMENTS
KEYCHAIN=()
if [[ $1 == release ]]; then
  security unlock-keychain -p "$(security find-generic-password -s "$SIGNING_KEYCHAIN_ITEM" -a "$APP_NAME" -w)" $SIGNING_KEYCHAIN
  ID=$(security find-identity -p codesigning $SIGNING_KEYCHAIN | awk '/"/{print $2; exit}')
  [[ -n $ID ]] || { echo "서명 인증서가 없습니다. tools/keys.sh 를 먼저 실행해 주세요."; exit 1 }
  KEYCHAIN=(--keychain $SIGNING_KEYCHAIN)
else
  ID=$(security find-identity -v -p codesigning | awk '/Apple Development|Developer ID Application/{print $2; exit}')
fi
if [[ $1 == release || -z $ID ]]; then
  # Apple 이 준 인증서가 아니면 앱이 자기 프레임워크도 남의 것으로 보므로 불러오게 허용한다.
  /usr/libexec/PlistBuddy -c "Add :com.apple.security.cs.disable-library-validation bool true" $ENTITLEMENTS
fi
sign() { codesign --force --options runtime $KEYCHAIN --sign ${ID:--} "$@" 2>&1 | grep -v 'replacing existing' || true }
xattr -cr $APP
find $APP/Contents -type f -perm +111 -not -path '*/_CodeSignature/*' -print0 |
  while IFS= read -r -d '' item; do
    [[ $(file -b "$item") == Mach-O* ]] || continue
    # 애플 실리콘 전용이므로 함께 들어온 인텔용 코드는 뺀다.
    if [[ $(lipo -archs "$item") == *x86_64*arm64* ]]; then
      lipo "$item" -thin arm64 -output $WORK/thin
      cat $WORK/thin > "$item"
    fi
    sign "$item"
  done
find $APP/Contents -depth \( -name '*.framework' -o -name '*.xpc' -o -name '*.appex' -o -name '*.app' -o -name '*.dylib' \) -print0 |
  while IFS= read -r -d '' item; do sign "$item"; done
sign --entitlements $ENTITLEMENTS $APP
codesign --verify --deep --strict $APP
# 업데이트 도구의 서명자가 앱과 다르면 앱의 요청을 거부해 업데이트가 안 된다.
team() { codesign -dv "$1" 2>&1 | grep TeamIdentifier }
UPDATER=$APP/Contents/Frameworks/Sparkle.framework/Versions/B/Autoupdate
[[ $(team $APP) == $(team $UPDATER) ]] || { echo "업데이트 도구의 서명이 앱과 다릅니다."; exit 1 }

mkdir -p $DIST
[[ -e "$DIST/$APP_NAME.app" ]] && mv "$DIST/$APP_NAME.app" "$WORK/previous.app"
mv $APP $DIST/
echo "완료: $DIST/$APP_NAME.app ($APP_VERSION, iTerm2 $ITERM_VERSION)"
