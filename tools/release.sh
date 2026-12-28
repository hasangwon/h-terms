#!/bin/zsh
# 커밋된 코드만으로 새로 빌드해 GitHub Releases 에 올린다. 설치된 앱은 여기서 새 버전을 받는다.
# 올리기 전에 config.sh 의 APP_VERSION 을 올리고 CHANGELOG.md 에 그 버전을 적는다.
#   release.sh           빌드하고 올린다
#   release.sh --check   올리지 않고 압축 파일까지만 만든다
set -e
source ${0:A:h}/config.sh
export GH_TOKEN=$(gh auth token --user ${REPO%%/*})

[[ -d $SRC ]] && $ROOT/tools/save.sh
$ROOT/tools/test.sh
[[ -z $(git -C $ROOT status --porcelain) ]] || { echo "커밋하지 않은 변경이 있습니다."; exit 1 }
COMMIT=$(git -C $ROOT rev-parse HEAD)
TAG=v$APP_VERSION
NOTES=$(awk -v version="## $APP_VERSION" '$0 == version {on = 1; next} /^## / {on = 0} on' $ROOT/CHANGELOG.md)
[[ -n ${NOTES//[[:space:]]/} ]] || { echo "CHANGELOG.md 에 $APP_VERSION 내용이 없습니다."; exit 1 }
if [[ $1 != --check ]]; then
  gh release view $TAG -R $REPO > /dev/null 2>&1 && { echo "$TAG 는 이미 올라가 있습니다. APP_VERSION 을 올려 주세요."; exit 1 }
fi

# 빌드한 경로가 앱 안에 남는다. 사용자 이름이 드러나지 않는 곳에서 빌드한다.
WORK=$(mktemp -d /Users/Shared/h-terms.XXXXXX)
git clone --quiet $ROOT $WORK/h-terms
$WORK/h-terms/tools/setup.sh
$WORK/h-terms/tools/build.sh
$WORK/h-terms/tools/package.sh release
APP=$WORK/h-terms/dist/$APP_NAME.app

# 이 맥의 사용자 이름, 인증서, 키가 앱에 들어갔으면 올리지 않는다.
FOUND=$(LC_ALL=C grep -rlaE "/Users/$USER|Apple Development: |sk-ant-[A-Za-z0-9_-]{8}|gh[pousr]_[A-Za-z0-9]{30}" $APP || true)
[[ -z $FOUND ]] || { echo "개인정보가 들어 있어 올리지 않습니다:"; echo $FOUND; exit 1 }

mkdir -p $DIST
ZIP=$DIST/$APP_NAME.zip
rm -f $ZIP
ditto -c -k --keepParent $APP $ZIP
BUILD_NUMBER=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" $APP/Contents/Info.plist)
MINIMUM_SYSTEM=$(/usr/libexec/PlistBuddy -c "Print :LSMinimumSystemVersion" $APP/Contents/Info.plist)
rm -rf $WORK
echo "압축: $ZIP"

# 설치된 앱이 읽는 업데이트 안내
SIGNATURE=$(security find-generic-password -s "$UPDATE_KEY_ITEM" -a "$APP_NAME" -w | swift $ROOT/tools/sign.swift sign $ZIP)
FEED=$DIST/appcast.xml
PLAIN_NOTES=$(sed 's/`//g' <<< $NOTES | sed '/./,$!d')
cat > $FEED <<END
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>$APP_NAME</title>
    <item>
      <title>$APP_NAME $APP_VERSION</title>
      <pubDate>$(LC_ALL=C date -R)</pubDate>
      <sparkle:version>$BUILD_NUMBER</sparkle:version>
      <sparkle:shortVersionString>$APP_VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MINIMUM_SYSTEM</sparkle:minimumSystemVersion>
      <sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements>
      <sparkle:fullReleaseNotesLink>https://github.com/$REPO/blob/main/CHANGELOG.md</sparkle:fullReleaseNotesLink>
      <description sparkle:format="plain-text"><![CDATA[$PLAIN_NOTES]]></description>
      <enclosure url="https://github.com/$REPO/releases/download/$TAG/$APP_NAME.zip" length="$(stat -f %z $ZIP)" type="application/octet-stream" sparkle:edSignature="$SIGNATURE"/>
    </item>
  </channel>
</rss>
END
xmllint --noout $FEED
echo "업데이트 안내: $FEED"
[[ $1 == --check ]] && exit

git -C $ROOT fetch --quiet origin
git -C $ROOT merge-base --is-ancestor $COMMIT origin/main || { echo "먼저 푸시해 주세요."; exit 1 }
gh release create $TAG $ZIP $FEED -R $REPO --target $COMMIT --title "$APP_NAME $APP_VERSION" --notes "$NOTES" --latest
