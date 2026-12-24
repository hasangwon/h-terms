#!/bin/zsh
# 커밋된 코드만으로 새로 빌드해 GitHub Releases 에 올린다.
#   release.sh           빌드하고 올린다
#   release.sh --check   올리지 않고 압축 파일까지만 만든다
set -e
source ${0:A:h}/config.sh
export GH_TOKEN=$(gh auth token --user ${REPO%%/*})

[[ -d $SRC ]] && $ROOT/tools/save.sh
[[ -z $(git -C $ROOT status --porcelain) ]] || { echo "커밋하지 않은 변경이 있습니다."; exit 1 }
COMMIT=$(git -C $ROOT rev-parse HEAD)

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
rm -rf $WORK
echo "압축: $ZIP"
[[ $1 == --check ]] && exit

git -C $ROOT fetch --quiet origin
git -C $ROOT merge-base --is-ancestor $COMMIT origin/main || { echo "먼저 푸시해 주세요."; exit 1 }
N=$(gh release list -R $REPO --limit 100 --json tagName --jq "[.[] | select(.tagName | startswith(\"v$ITERM_VERSION-\"))] | length")
TAG=v$ITERM_VERSION-$((N + 1))
gh release create $TAG $ZIP -R $REPO --target $COMMIT --title "$APP_NAME ${TAG#v}" --notes "iTerm2 $ITERM_VERSION 기반. 애플 실리콘 맥, macOS 13 이상."
