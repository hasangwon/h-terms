#!/bin/zsh
# 소스를 빌드한다. 결과: build/Deployment/iTerm2.app (서명 전)
#   build.sh      배포용. 전체를 한 덩어리로 최적화하므로 오래 걸린다.
#   build.sh dev  개발용. 바뀐 파일만 컴파일한다. 결과는 build-dev/ 에 따로 둔다.
set -e
source ${0:A:h}/config.sh
MODE=()
if [[ $1 == dev ]]; then
  BUILD=$ROOT/build-dev
  MODE=(SWIFT_COMPILATION_MODE=singlefile SWIFT_OPTIMIZATION_LEVEL=-Onone)
fi
mkdir -p $BUILD
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
cd $SRC
cp plists/release-iTerm2.plist plists/iTerm2.plist
cp -f xcstrings/Localizable.xcstrings sources/Localizable.xcstrings
LOG=$BUILD/build.log
if ! xcodebuild -scheme iTerm2 -configuration Deployment -destination 'platform=macOS' \
    -skipPackagePluginValidation CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=YES SYMROOT=$BUILD OBJROOT=$BUILD/obj ENABLE_ADDRESS_SANITIZER=NO $MODE > $LOG 2>&1; then
  grep -E 'error:' $LOG | sort -u | head -30
  echo "빌드 실패. 전체 기록: $LOG"
  exit 1
fi
grep -E "sources/Launcher/.*warning:" $LOG | sort -u || true
echo "빌드 완료"
