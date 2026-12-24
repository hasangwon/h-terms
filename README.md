# H-Terms

iTerm2 창을 여러 개 띄워 놓고 쓰다가, 한 창에 세로 탭으로 모으려고 만든 맥용 터미널.

iTerm2 3.7.10 소스에 사이드바 기능을 더해 빌드했다. 글꼴, 단축키, 창 나누기 같은 나머지는 iTerm2 그대로다.
설정을 따로 저장해서 원래 쓰던 iTerm2와 같이 켜 둬도 된다.

<img src="docs/sidebar.png" width="260">

## 되는 것

- 탭마다 폴더 이름을 크게, 제목을 그 아래 작게 보여준다.
- 자주 쓰는 명령을 실행 항목으로 등록해 두고, 폴더만 골라서 새 탭으로 연다.
- 실행 항목에 그룹과 색을 정해 두면 탭이 알아서 묶인다.
- 일하는 중, 끝남, 답 기다림이 탭에 표시된다. 끝난 표시는 그 탭을 보면 지워진다.
- 탭을 우클릭해서 제목을 바꿀 수 있다.

## 설치

애플 실리콘(M1 이후) 맥, macOS 13 이상.

```bash
curl -fsSL https://raw.githubusercontent.com/hasangwon/h-terms/main/install.sh | zsh
```

`~/Applications`에 설치된다. 업데이트할 때도 같은 명령을 쓴다.
[Releases](https://github.com/hasangwon/h-terms/releases)가 비어 있으면 아직 올린 앱이 없는 것이니 직접 빌드한다.

사용법은 [docs/guide.md](docs/guide.md)에 있다.

## 직접 빌드

Xcode 27.3에서 빌드했다. 배포용 빌드는 M 시리즈 8코어에서 15분쯤 걸린다.

```bash
git clone https://github.com/hasangwon/h-terms.git
cd h-terms
tools/setup.sh                  # iTerm2 소스를 받고 변경을 넣는다
tools/build.sh
tools/package.sh                # dist/H-Terms.app
./install.sh dist/H-Terms.app
```

## 구조

```
Launcher/       새로 만든 코드. 실행 항목, + 막대, 탭 상태 표시
iterm2.patch    기존 iTerm2 파일을 고친 내용
assets/         아이콘
tools/          받기, 빌드, 묶기, 배포 스크립트
docs/           사용법
```

iTerm2 소스는 용량이 커서 넣지 않았다. `tools/setup.sh`가 공식 저장소에서 받아 `src/`에 둔다.

## 알아둘 것

- 애플 공증을 받지 않았다. 브라우저로 받으면 처음 열 때 맥이 막는다. 위 명령으로 설치하면 보통 막히지 않는다.
- iTerm2 새 버전이 나오면 알림만 뜬다. 그대로 덮으면 사이드바가 없어지기 때문에 자동 설치는 막아 뒀다.
- iTerm2 제작자와는 관계없는 개인 빌드다.

## 라이선스

iTerm2를 따른다. GPL v2 이상이고, 포함된 라이브러리 때문에 실질적으로 v3다. [LICENSE](LICENSE), [COPYING](COPYING)
