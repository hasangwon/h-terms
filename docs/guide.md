# 사용법

## 탭

- 새 탭: 사이드바 아래 `+ 새 터미널`
- 폴더 골라서 열기, 실행 항목: 그 옆 화살표 또는 메뉴 막대 `셸 > 실행 항목`
- 제목 수정: 탭 우클릭 > `제목 수정…` (비우면 자동 제목)

## 실행 항목

화살표 메뉴 > `실행 항목 추가…`

| 항목 | 설명 |
|---|---|
| 이름, 아이콘 | 메뉴와 탭 묶음에 표시 |
| 색 | 묶음 색. 새 항목은 안 쓰는 색으로 자동 지정 |
| 탭 그룹 | 비우면 항목마다 따로 묶음. 같은 이름을 적은 항목끼리는 한 묶음, 색 공유 |
| 명령 | 셸에 입력할 명령 |
| 폴더 | 매번 선택 / 항상 같은 폴더 / 홈 폴더 |
| 추가 동작 | 명령 뒤에 붙일 옵션 |
| 환경 변수 | 해당 탭에만 적용 |

Claude Code 예시: 명령 `claude`, 추가 동작 `이어 하기` `--resume`

이름, 아이콘, 색 변경은 열린 묶음에도 바로 반영

설정 파일에 평문으로 저장됨. API 키, 비밀번호 입력 금지

## 탭 표시

| 표시 | 상태 | 해제 |
|---|---|---|
| 파란 고리 | 작업 중 | 작업 종료 |
| 초록 체크 | 완료 | 탭 확인 |
| 주황 느낌표 | 응답 대기 | 응답 |
| 빨간 X | 실패 | 탭 확인 |

Claude Code는 훅 설치 없이 동작. 상태를 알리지 않는 일반 명령(`npm run dev` 등)은 표시 없음

## 설정 옮기기

H-Terms 종료 후 실행

```bash
# 기존 맥
defaults export local.iterm-one.data ~/Desktop/h-terms.plist

# 새 맥
defaults import local.iterm-one.data ~/Desktop/h-terms.plist
```

등록한 명령과 최근 폴더 경로 포함. 공개된 곳에 업로드 금지

## 업데이트

- 자동 확인. 새 버전이 있으면 변경 내용과 함께 알림
- 직접 확인: 메뉴 막대 `H-Terms > 업데이트 확인…`
- 자동 확인 끄기: `설정 > 일반 > 소프트웨어 업데이트`

## 문제 신고

메뉴 막대 `도움말 > 문제 신고…`. 버전이 채워진 GitHub 이슈가 열림

## 삭제

`~/Applications/H-Terms.app` 삭제. 설정까지 지우려면

```bash
defaults delete local.iterm-one.data
```

## 개발

`src/` 수정 후

```bash
tools/test.sh                                 # 테스트. 빌드 없이 몇 초
tools/build.sh dev && tools/package.sh dev    # 개발용 빌드
tools/save.sh                                 # 수정 내용을 Launcher/, iterm2.patch 로 저장
git commit -am "..." && git push
```

새 파일은 `src/sources/Launcher/` 안에만 추가

## 배포

1. `tools/config.sh`의 `APP_VERSION` 올리기
2. `CHANGELOG.md`에 같은 버전 내용 추가
3. 커밋, 푸시 후 `tools/release.sh`

처음 한 번은 `tools/keys.sh`로 서명 키 생성. 키는 이 맥의 키체인에만 저장. 업데이트 키를 잃으면 기존 사용자는 재설치 필요

## iTerm2 버전 올리기

```bash
tools/setup.sh 3.7.11
```

충돌 파일이 출력되면 수정 후 빌드

## 실행이 막힐 때

`시스템 설정 > 개인정보 보호 및 보안 > 그래도 열기`
