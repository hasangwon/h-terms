# 이 빌드의 신원. 여기만 바꾸면 이름과 저장 위치가 함께 바뀐다.
APP_NAME="H-Terms"
APP_VERSION="1.0.0"
DEVELOPER="hasangwon"
BUNDLE_ID="local.iterm-one.main"
# 설정과 데이터를 정식 iTerm 과 섞이지 않게 두는 이름
SUITE="local.iterm-one.data"
REPO="hasangwon/h-terms"
# 업데이트 파일의 서명을 확인하는 공개 키. keys.sh 가 알려 준다.
UPDATE_KEY="pCiGv6M5JBukD5Lg7OOCRqLz3/m4duF7UdgkwbV0Itw="
UPDATE_KEY_ITEM="$APP_NAME update key"
SIGNING_KEYCHAIN_ITEM="$APP_NAME signing keychain"
SIGNING_KEYCHAIN="$HOME/Library/Keychains/$APP_NAME-signing.keychain-db"
# 바탕이 되는 iTerm2 버전. setup.sh 가 바꾼다.
ITERM_VERSION="3.7.10"

ROOT=${0:A:h:h}
SRC=$ROOT/src
BUILD=$ROOT/build
DIST=$ROOT/dist
