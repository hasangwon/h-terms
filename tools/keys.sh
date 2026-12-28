#!/bin/zsh
# 배포에 쓰는 키 두 개를 이 맥의 키체인에 만든다. 이미 있으면 그대로 둔다.
#   업데이트 키   앱이 업데이트 파일을 확인할 때 쓴다. 공개 키는 config.sh 의 UPDATE_KEY.
#   서명 인증서   버전이 바뀌어도 macOS 가 같은 앱으로 보게 한다. 이름 말고는 아무 정보도 없다.
# 업데이트 키를 잃으면 이미 설치된 앱은 새 버전을 받지 못하고 다시 설치해야 한다.
set -e
source ${0:A:h}/config.sh

stored() { security find-generic-password -s "$1" -a "$APP_NAME" -w 2>/dev/null }
# 비밀 값이 프로세스 목록에 보이지 않게 표준 입력으로 넘긴다.
store() { print -r -- "add-generic-password -s \"$1\" -a \"$APP_NAME\" -w \"$2\"" | security -i }

if ! stored $UPDATE_KEY_ITEM > /dev/null; then
  store $UPDATE_KEY_ITEM "$(swift $ROOT/tools/sign.swift new)"
  echo "업데이트 키를 만들었습니다."
fi

if [[ ! -e $SIGNING_KEYCHAIN ]]; then
  WORK=$(mktemp -d)
  trap 'rm -rf "$WORK"' EXIT
  PASSWORD=$(/usr/bin/openssl rand -hex 24)
  cat > $WORK/cert.cnf <<END
[req]
distinguished_name = name
x509_extensions = usage
prompt = no
[name]
CN = $APP_NAME
[usage]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
END
  /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config $WORK/cert.cnf \
    -keyout $WORK/key.pem -out $WORK/cert.pem 2>/dev/null
  /usr/bin/openssl pkcs12 -export -inkey $WORK/key.pem -in $WORK/cert.pem -out $WORK/cert.p12 -passout pass:temporary
  security create-keychain -p $PASSWORD $SIGNING_KEYCHAIN
  trap 'rm -rf "$WORK"; security delete-keychain $SIGNING_KEYCHAIN' EXIT
  security set-keychain-settings $SIGNING_KEYCHAIN
  security import $WORK/cert.p12 -k $SIGNING_KEYCHAIN -P temporary -T /usr/bin/codesign > /dev/null
  security set-key-partition-list -S apple-tool:,apple: -s -k $PASSWORD $SIGNING_KEYCHAIN > /dev/null
  store $SIGNING_KEYCHAIN_ITEM $PASSWORD
  trap 'rm -rf "$WORK"' EXIT
  echo "서명 인증서를 만들었습니다."
fi

echo "UPDATE_KEY=\"$(stored $UPDATE_KEY_ITEM | swift $ROOT/tools/sign.swift public)\""
