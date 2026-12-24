#!/bin/zsh
# src/ 에서 고친 것을 레포에 담는다. 새 파일은 Launcher/ 로, 기존 iTerm2 파일을 고친 것은 iterm2.patch 로 간다.
set -e
source ${0:A:h}/config.sh
cd $SRC
# 의존 라이브러리를 다시 만든 결과는 우리 변경이 아니다.
git diff --binary --ignore-submodules HEAD -- . \
  ':(exclude)sources/Launcher' ':(exclude)last-xcode-version' ':(exclude,glob)**/*.framework/**' > $ROOT/iterm2.patch
rsync -a --delete --exclude .DS_Store sources/Launcher/ $ROOT/Launcher/
OTHERS=$(git ls-files --others --exclude-standard | grep -vE '^sources/Launcher/|\.framework/' || true)
[[ -z $OTHERS ]] || { echo "Launcher 밖에 새로 만든 파일은 담기지 않습니다:"; echo $OTHERS; exit 1 }
git -C $ROOT status --short Launcher iterm2.patch
