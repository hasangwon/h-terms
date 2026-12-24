#!/bin/zsh
# src/ 를 「iTerm2 정식 소스 + 우리 변경」으로 만든다.
#   setup.sh          처음 받을 때
#   setup.sh 3.7.11   새 iTerm2 버전으로 올릴 때
set -e
source ${0:A:h}/config.sh
VERSION=${1:-$ITERM_VERSION}

if [[ -d $SRC ]]; then
  $ROOT/tools/save.sh
  if [[ -n $(git -C $ROOT status --porcelain Launcher iterm2.patch) ]]; then
    echo "src 에 커밋하지 않은 변경이 있습니다. 커밋한 뒤 다시 실행해 주세요."
    exit 1
  fi
  git -C $SRC fetch --depth 1 origin tag v$VERSION
  git -C $SRC checkout --quiet --force v$VERSION
else
  git clone --depth 1 --branch v$VERSION -c advice.detachedHead=false https://github.com/gnachman/iTerm2.git $SRC
fi
sed -i '' "s/^ITERM_VERSION=.*/ITERM_VERSION=\"$VERSION\"/" $ROOT/tools/config.sh

echo "의존 라이브러리를 준비합니다."
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
LOGS=$BUILD/deps
mkdir -p $LOGS
cd $SRC
git submodule update --init --recursive --depth 1 --jobs 8 \
  submodules/{NMSSH,CoreParse,Sparkle,libsixel,fmdb,iTerm2-shell-integration,MultiCursor,SwiftyMarkdown,Highlightr,powerline-extra-symbols,BTree,SFSymbolEnum,iterm2-companion-relay} \
  Companion/CompanionCore/Sources/CNoise/vendor > $LOGS/submodules.log 2>&1
xcrun metal --version > /dev/null 2>&1 || xcodebuild -downloadComponent MetalToolchain

# Swift 로 된 것은 지금 쓰는 Xcode 로 다시 만들어야 불러올 수 있다.
UNSIGNED=(CODE_SIGN_IDENTITY= CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO)
pids=()
make BUILD_DIR=$BUILD SwiftyMarkdown Highlightr > $LOGS/markdown.log 2>&1 & pids+=$!
make BUILD_DIR=$BUILD BetterFontPicker ColorPicker > $LOGS/pickers.log 2>&1 & pids+=$!
make BUILD_DIR=$BUILD SearchableComboListView > $LOGS/combo.log 2>&1 & pids+=$!
(cd submodules/NMSSH && xcodebuild -project NMSSH.xcodeproj -target NMSSH -configuration Release \
  CONFIGURATION_BUILD_DIR=$LOGS/NMSSH ARCHS=arm64 ONLY_ACTIVE_ARCH=YES $UNSIGNED) > $LOGS/nmssh.log 2>&1 & pids+=$!
for pid in $pids; do
  wait $pid || { echo "의존 라이브러리를 만들지 못했습니다. 기록: $LOGS"; exit 1 }
done
rm -rf $SRC/ThirdParty/NMSSH.framework
cp -R $LOGS/NMSSH/NMSSH.framework $SRC/ThirdParty/
# 이 기록이 지금 Xcode 와 다르면 iTerm2 빌드가 의존 라이브러리를 전부 다시 만들려고 한다.
xcodebuild -version > last-xcode-version

echo "우리 변경을 넣습니다."
cp -R $ROOT/Launcher $SRC/sources/
git add -N sources/Launcher
if ! git apply --3way --whitespace=nowarn $ROOT/iterm2.patch; then
  echo "겹치는 곳이 있습니다. 아래 파일을 고친 뒤 빌드해 주세요."
  git diff --name-only --diff-filter=U
  exit 1
fi
git reset --quiet
git add -N sources/Launcher
echo "준비됨: iTerm2 $VERSION"
