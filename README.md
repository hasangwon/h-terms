# H-Terms

iTerm2 기반 세로 탭 터미널 (macOS)

## 기능

- 세로 탭에 폴더 이름과 제목 표시
- 실행 항목 등록, 폴더 골라서 새 탭으로 실행
- 탭 그룹, 색
- 작업 중 / 완료 / 응답 대기 표시
- 탭 제목 수정
- 앱 안에서 업데이트

## 설치

애플 실리콘(M1 이후), macOS 13 이상. 인텔 맥 미지원

```bash
curl -fsSL https://raw.githubusercontent.com/hasangwon/h-terms/main/install.sh | zsh
```

- 사용법: [docs/guide.md](docs/guide.md)
- 변경 기록: [CHANGELOG.md](CHANGELOG.md)
- 문제 신고: [Issues](https://github.com/hasangwon/h-terms/issues)

## 빌드

Xcode 27.3

```bash
git clone https://github.com/hasangwon/h-terms.git
cd h-terms
tools/setup.sh
tools/build.sh
tools/package.sh
./install.sh dist/H-Terms.app
```

## 구조

```
Launcher/       추가한 코드
iterm2.patch    iTerm2 수정 내용
assets/         아이콘
tools/          빌드, 배포 스크립트
tests/          테스트
docs/           사용법
```

## 라이선스

[GPL](LICENSE) (iTerm2 3.7.10 기반)

## 화면

<img src="docs/images/window.png" width="600">
