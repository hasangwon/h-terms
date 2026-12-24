#!/bin/zsh
# H-Terms 를 ~/Applications 에 설치한다. 이미 있으면 새 버전으로 바꾼다.
#   curl -fsSL https://raw.githubusercontent.com/hasangwon/h-terms/main/install.sh | zsh
#   ./install.sh dist/H-Terms.app     직접 빌드한 앱을 설치할 때
set -e

main() {
NAME=H-Terms
URL=https://github.com/hasangwon/h-terms/releases/latest/download/$NAME.zip
DEST=$HOME/Applications/$NAME.app
NEW=$HOME/Applications/.$NAME.new.app
OLD=$HOME/Applications/.$NAME.old.app

[[ $(sysctl -n hw.optional.arm64 2>/dev/null) == 1 ]] || { echo "애플 실리콘(M1 이후) 맥에서만 됩니다."; exit 1 }
[[ $(sw_vers -productVersion | cut -d. -f1) -ge 13 ]] || { echo "macOS 13 이상이 필요합니다."; exit 1 }

mkdir -p $HOME/Applications
rm -rf $NEW $OLD
if [[ -n $1 ]]; then
  cp -cR $1 $NEW
else
  TEMP=$(mktemp -d)
  trap 'rm -rf $TEMP' EXIT
  echo "내려받는 중..."
  curl -fL --progress-bar -o $TEMP/$NAME.zip $URL
  ditto -x -k $TEMP/$NAME.zip $TEMP
  mv $TEMP/$NAME.app $NEW
fi
codesign --verify --deep --strict $NEW

# 켜져 있으면 끄지 않고 기다린다. H-Terms 안에서 실행했을 수도 있으므로, 창이 닫혀도 살아 있게 따로 띄운다.
SWAP='while pgrep -f "^$1/Contents/MacOS/" > /dev/null; do sleep 0.5; done
[[ ! -e $1 ]] || mv $1 $3
mv $2 $1
rm -rf $3'
if pgrep -f "^$DEST/Contents/MacOS/" > /dev/null; then
  nohup zsh -c $SWAP swap $DEST $NEW $OLD > /dev/null 2>&1 < /dev/null &!
  echo "받아 두었습니다. $NAME 를 종료하면 새 버전으로 바뀝니다."
else
  zsh -c $SWAP swap $DEST $NEW $OLD
  echo "설치됨: $DEST"
fi
}

# 끝까지 내려받은 뒤에만 실행되도록 맨 마지막에 부른다.
main "$@"
