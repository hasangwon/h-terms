# 이 빌드의 신원. 여기만 바꾸면 이름과 저장 위치가 함께 바뀐다.
APP_NAME="H-Terms"
BUNDLE_ID="local.iterm-one.main"
# 설정과 데이터를 정식 iTerm 과 섞이지 않게 두는 이름
SUITE="local.iterm-one.data"
REPO="hasangwon/h-terms"
# 바탕이 되는 iTerm2 버전. setup.sh 가 바꾼다.
ITERM_VERSION="3.7.10"

ROOT=${0:A:h:h}
SRC=$ROOT/src
BUILD=$ROOT/build
DIST=$ROOT/dist
