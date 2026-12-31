# Dual Claude · Claude 데스크톱: Windows에서 두 개 이상의 계정을 동시에 사용하기

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · **한국어**

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)

*이 문서는 AI로 번역되었습니다. 수정 사항은 pull request로 보내 주시면 환영합니다.*

Windows에서 기본 앱과 동시에 **다른 계정으로 두 번째(또는 세 번째...) Claude 데스크톱 앱**을 사용하세요. 추가 앱마다 자체 데이터 폴더, 자체 작업 표시줄 단추, 자체 색상의 아이콘이 있습니다. 가상 머신도, 두 번째 Windows 사용자도 필요 없습니다.

> 비공식 커뮤니티 해결책입니다. Anthropic과 제휴하거나 Anthropic의 승인을 받은 것이 아닙니다. 문서화되지 않은 앱 동작에 의존하므로 Claude 업데이트 후 작동하지 않을 수 있습니다.

![PC는 한 대. Claude는 둘.](docs/images/overview.ko.webp)

## 버전 2.5의 새로운 기능

- **계정 창.** 바로 가기 *Dual Claude*가 이 PC의 모든 계정을 보여 줍니다. 열기, 로그인, 옵션 변경, 제거를 여기서 할 수 있습니다.
- **보드 창.** 바로 가기 *Claude Board*가 메모를 세 열로 보여 줍니다. 메모를 쓰고, 전체를 검색하고, 작업을 할 일로 되돌릴 수 있습니다.
- **Claude Code가 새 메모를 알려 줍니다.** 선택하면 세션을 시작할 때 알려 줍니다. 하다 멈춘 작업은 두 시간 뒤 다시 비게 되고, 끝난 작업을 다른 AI가 확인할 수 있습니다.
- **보드를 여러 PC에서 쓸 수 있습니다.** 모든 PC가 볼 수 있는 폴더에 두면 됩니다.
- **두 번째 ChatGPT 앱**을 별도 계정으로 쓸 수 있습니다(`-App ChatGPT`).
- Claude **업데이트 후 다시 열기**와, 기본 계정의 **Claude Code 채팅을 다른 계정으로 복사**하기.
- 선택 사항 **[background-pills](https://github.com/MarcoDeliaBot/claude-code-background-pills)**: Claude Code의 한 줄에 백그라운드 작업을 보여 줍니다. PC에 Git이 있으면 wrong-once가 이제 플러그인으로 설치되어 Claude를 멈출 수도 있습니다.
- **macOS와 Linux**를 실험적으로 지원합니다. [macOS와 Linux](#mac-linux)를 참고하세요.

## 버전 2.4의 새로운 기능

- **설치 창.** `Setup.cmd`를 두 번 클릭하고 원하는 항목에 체크한 뒤 설치를 누르세요. 다시 열면 켜거나 끌 수 있습니다. 이 안내서의 아홉 개 언어를 지원합니다.
- **다른 AI도 보드 사용.** 허용하면 PC의 ChatGPT (Codex), Cursor 등 다른 AI도 메모를 읽고 쓸 수 있습니다. [공유 보드](#board)를 참고하세요.
- **선택 스킬 두 가지**(모든 계정 공용): 프로젝트에서 이미 한 실수를 기록하는 [wrong-once](https://github.com/MarcoDeliaBot/wrong-once)와 페이지로 답하는 [reply-as-page](https://github.com/MarcoDeliaBot/reply-as-page). 기본적으로 꺼져 있습니다.

## 버전 2.3의 새로운 기능

- **공유 보드(선택 사항)**: PC의 Claude 계정들이 서로 아이디어와 작업을 남길 수 있습니다. `-Board`로 켭니다. [공유 보드](#board)를 참고하세요.
- **스크립트 위치가 `%USERPROFILE%\ClaudeProfiles\app`으로 바뀌었습니다**(AppData 밖). 이전에는 Claude 안에서 설치를 실행하면 바로 가기가 이전 스크립트를 계속 사용할 수 있었습니다.

## 버전 2.2의 새로운 기능

- **색상 테두리(선택 사항)** 를 프로필 창 둘레에 표시하고 작은 탭에 이름을 보여 줍니다. 어느 계정에 입력하고 있는지 바로 알 수 있습니다. `-Frame`으로 켭니다.

## 버전 2.1의 새로운 기능

- **악센트 문자나 한글 등이 포함된 사용자 이름에서도 작동합니다.** 이전에는 그런 PC에서 바로 가기가 아무 동작도 하지 않았습니다.
- **프로필 2가 더 이상 프로필 20~29와 혼동되지 않습니다.**
- **더 안전한 로그인.** 한 번에 하나의 전달기만 대기하며, 오래된 링크는 무시됩니다.
- **Claude Code 설정, 메모리, 기록을 프로필별로 분리**할 수 있습니다(선택 사항, `-SeparateCode`).
- **Claude를 시작할 수 없으면 오류 메시지가 표시됩니다.** 이전에는 아무것도 표시되지 않았습니다. Windows가 앱의 직접 실행을 거부하면 별칭 `claude-desktop.exe`를 사용합니다.

업데이트하려면 새 버전을 다운로드하고 같은 옵션으로 `Install.ps1`을 다시 실행하세요. 로그인된 상태가 유지됩니다.

## 버전 2의 새로운 기능

- **추가 앱에서 확장 프로그램이 작동합니다.** 이제 데이터 폴더는 AppData 밖의 `%USERPROFILE%\ClaudeProfiles\claude-2`입니다. AppData 안에 있던 버전 1의 폴더에서는 Windows-MCP나 Filesystem 같은 확장 프로그램이 설치되지 않았습니다.
- **번호가 매겨진 프로필.** `-Number 3`은 세 번째 계정, `-Number 4`는 네 번째 계정을 준비합니다.
- **프로필마다 자체 작업 표시줄 단추와 아이콘 색상**: 2는 파란색, 3은 초록색, 4는 보라색, 5부터는 회색입니다. 기본 앱은 주황색 아이콘을 유지합니다.
- **`Move-ClaudeProfile.ps1`** 은 버전 1의 프로필을 새 폴더로 복사하므로 계정이 로그인된 상태로 유지됩니다. [버전 1에서 업데이트](#upgrade)를 참고하세요.

## 문제

두 번째 인스턴스를 여는 것은 쉬운 부분이고, 여러 곳에 이미 설명되어 있습니다:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Claude 데스크톱이 MSIX 패키지로 설치된 경우(Microsoft Store 또는 MSIX 설치 프로그램), 그다음 세 가지 문제가 생깁니다.

### 1. 로그인할 수 없음

Google로 로그인하면 브라우저가 `claude://login/...` 링크를 통해 결과를 앱에 돌려줍니다.

1. Windows는 이 링크를 **패키지의 프로토콜 등록**을 통해 엽니다. 이 경로는 `HKCU\Software\Classes\claude`를 무시하므로 레지스트리를 수정해도 소용없고, 어차피 Claude가 시작할 때마다 이 키를 다시 씁니다.
2. 그래서 링크는 항상 `--user-data-dir` **없이** Claude를 시작하고 **기본** 인스턴스에 도달하며, 기본 인스턴스는 이를 버립니다.
3. 게다가 브라우저가 이미 claude.ai에 로그인되어 있으면 로그인 페이지가 앱에 아무것도 돌려주지 않습니다.

결과적으로 두 번째 창은 계속 로그인 화면에 머뭅니다.

### 2. 확장 프로그램이 설치되지 않음

Windows는 패키지 앱이 AppData에 쓰는 파일을 `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`의 전용 사본으로 리디렉션합니다. 데이터 폴더가 AppData에 있으면 Windows-MCP나 Filesystem 같은 확장 프로그램이 두 번째 앱에 설치되지 않습니다. 가능한 원인: Claude의 확장 프로그램 설치 프로그램이 작업 폴더의 실제 위치를 확인하고, 다른 곳에 있으면 거부합니다. AppData 밖의 데이터 폴더는 리디렉션되지 않으므로 그곳에서는 확장 프로그램이 설치됩니다.

### 3. 두 앱이 작업 표시줄 단추 하나를 공유

Windows는 작업 표시줄 단추를 앱 ID별로 묶는데, 두 인스턴스의 ID가 같습니다. 두 창이 같은 주황색 아이콘 아래에 묶입니다.

## 해결 방법

- `Watch-ClaudeLogin.ps1`은 Windows가 `claude://login/...` 링크로 Claude를 실행하는 것을 몇 분 동안 감시하다가, **같은 링크**로 추가 인스턴스를 시작합니다. Electron의 단일 인스턴스 잠금이 이 링크를 실행 중인 창에 전달하고, 그 창이 로그인을 완료합니다. `claude://login/` 링크만 전달되며, 그 안의 일회용 코드는 절대 로그에 기록되지 않습니다. 이 과정은 첫 로그인 때(또는 로그아웃한 후)에만 필요합니다.
- 프로필 N의 데이터 폴더는 AppData 밖의 `%USERPROFILE%\ClaudeProfiles\claude-N`입니다.
- `Start-ClaudeSecondary.ps1`은 인스턴스를 시작한 다음, 그 창에 자체 앱 ID(`ClaudeProfiles.ClaudeN`)와 아이콘을 설정합니다. 창을 닫으면 Windows가 이 설정을 잊으므로 바로 가기가 시작할 때마다 다시 설정합니다. 아이콘 파일도 AppData 밖에 있습니다. 패키지 앱의 창에서는 파일이 AppData에 있으면 작업 표시줄 아이콘이 빈 아이콘으로 표시되기 때문입니다.

## 요구 사항

- Windows 10/11
- **MSIX 패키지**로 설치된 Claude 데스크톱(Microsoft Store 또는 MSIX 설치 프로그램). 앱은 `C:\Program Files\WindowsApps\Claude_...`에 있습니다. 확인하려면:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  버전이 출력되면 문제없습니다. `SignatureKind`는 Microsoft Store면 `Store`, MSIX 설치 프로그램이면 `Developer`이며, 둘 다 작동합니다. 아무것도 출력되지 않으면 이 도구는 해당되지 않습니다.
- Windows PowerShell 5.1(기본 포함)

## 설치

1. 이 저장소를 다운로드하거나 클론합니다. ZIP으로 다운로드하면 파일이 `dual-claude-main` 폴더에 들어갑니다.
2. `scripts`가 들어 있는 폴더에서 PowerShell로 다음을 실행합니다:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

쉬운 방법: 기본 폴더의 `Setup.cmd`를 두 번 클릭하고 원하는 항목에 체크한 뒤 설치를 누르세요. 옵션을 붙이면 `Setup.cmd`는 창을 건너뜁니다.

프로필 2가 준비되고, 시작 메뉴와 바탕 화면에 바로 가기 두 개가 만들어집니다:

| 바로 가기 | 기능 |
|---|---|
| **Claude 2** | 두 번째 Claude 앱을 엽니다. 평소에는 이것을 사용하세요. |
| **Claude 2 - Login** | 두 번째 앱을 열고 로그인 전달기를 10분 동안 실행합니다. 로그인할 때만 사용하세요. |

세 번째 계정은 `-Number 3`을 붙여 다시 실행하세요. **Claude 3**와 **Claude 3 - Login**이 만들어집니다.

| 프로필 | 데이터 폴더 | 아이콘 |
|---|---|---|
| 1(기본 앱) | 변경 없음 | 주황색 |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | 파란색 |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | 초록색 |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | 보라색 |
| 5 이상 | `%USERPROFILE%\ClaudeProfiles\claude-N` | 회색 |

옵션: `-Number 3`으로 다른 프로필, `-Name "Claude Work"`로 바로 가기 이름 변경, `-DataDir "D:\Claude\work"`로 다른 데이터 폴더 사용(AppData 밖에 두세요), `-NoDesktop`으로 시작 메뉴에만 생성. 버전 1의 `-ProfileName` 옵션도 아직 작동하지만, 데이터 폴더를 다시 AppData에 두므로 권장하지 않습니다. `-SeparateCode`를 사용하면 이 프로필의 Claude Code 세션이 전용 폴더 `%USERPROFILE%\.claude-N`을 사용합니다(처음에는 비어 있습니다. 사용하지 않으면 모든 프로필이 `%USERPROFILE%\.claude`를 공유합니다). `-Frame`을 사용하면 창 둘레에 프로필 색상의 테두리와 이름을 표시합니다. 프로필이 열려 있는 동안 숨겨진 PowerShell 프로세스 하나가 실행됩니다. `-Board`, `-OtherAIs`, `-WrongOnce`, `-ReplyAsPage`는 보드, 다른 AI용 보드, 두 스킬을 모든 계정에서 켭니다. 생략하면 그대로 유지되고 `-WrongOnce:$false`로 끕니다. 직접 설치한 스킬은 절대 바꾸거나 제거하지 않습니다. `-BoardNews`는 기다리는 메모를 Claude Code가 알려 주게 하고, `-BoardDir "Z:\board"`는 보드를 다른 폴더에 두며, `-KeepOpen`은 앱 업데이트 후 프로필을 다시 엽니다. `-BackgroundPills`는 이 플러그인을 추가하고, `-App ChatGPT`는 Claude 대신 두 번째 ChatGPT 앱을 설정합니다. wrong-once에는 Python 3.9 이상이 필요합니다. PC에 Git이 있으면 플러그인으로 설치되어 Claude를 멈출 수도 있고, Git이 없으면 지침만 복사됩니다.

<a id="board"></a>

## 공유 보드

![“이 작업을 Claude 2에게 넘겨 줘” “보드를 읽어 줘” Claude 1, Claude 2, ChatGPT](docs/images/board.ko.webp)

- `-Board`로 설치하면 `%USERPROFILE%\ClaudeProfiles\board` 폴더가 생깁니다. 메모 하나가 파일 하나이며 `todo`(할 일)에서 `taken`(진행 중), `done`(완료)으로 옮겨지므로 두 Claude가 같은 작업을 하지 않습니다.
- **Claude Code**는 기본 앱과 추가 프로필에서 보드를 스스로 인식합니다. 한쪽에서 "이 작업을 Claude 1에게 넘겨 줘", 다른 쪽에서 "보드를 읽어 줘"라고 말하세요.
- **채팅**에서는 해당 폴더에 접근할 수 있는 Filesystem 확장 프로그램이 필요합니다. 그런 다음 "board 폴더의 README를 읽고 따라 줘"라고 말하세요.
- **ChatGPT, Cursor 등 다른 AI**도 `-OtherAIs`로 보드를 쓸 수 있습니다. 이 앱들이 읽는 폴더인 `%USERPROFILE%\.agents\skills`에 안내를 추가합니다. ChatGPT 데스크톱 앱에서는 왼쪽 위에서 **Codex**를 고르고 "dual-claude-board를 사용해서 보드를 읽어 줘"라고 말하세요. 일반 채팅은 보드를 읽을 수 있지만 쓸 수는 없습니다. 폴더에 쓸 권한을 요청할 수 있습니다. AI가 읽은 내용은 해당 운영 회사로 전송됩니다. 브라우저의 ChatGPT는 PC의 폴더를 읽을 수 없습니다.
- 'Claude Code가 새 메모를 알려 줌'(`-BoardNews`)을 켜면 세션을 시작할 때 기다리는 메모를 Claude Code가 알려 줍니다. 켜지 않으면 알림은 없습니다. AI는 요청할 때만 보드를 읽습니다.
- 바로 가기 *Claude Board*는 AI에게 묻지 않고 보드를 창으로 엽니다.
- 맡은 작업이 두 시간 동안 진행되지 않으면 다시 비게 됩니다. 이미 한 일은 메모에 남습니다.
- 작업을 확인받으려면 누가 확인할지 메모에 쓰세요. 두 번째 AI가 실제 결과물을 보고 알아낸 내용을 적습니다.
- **여러 PC:** 모든 PC가 볼 수 있는 폴더(네트워크, OneDrive, Dropbox)에 보드를 두고 각 PC에서 같은 폴더를 선택하세요. 동기화 폴더라면 동기화가 끝난 뒤에 다른 PC가 같은 메모를 맡게 하세요. 그 PC가 꺼져 있으면 다시 켜질 때까지 보드를 쓸 수 없습니다.
- 메모는 명령이 아닙니다. Claude는 사용자가 요청할 때만 작업을 시작하고, 삭제, 결제, 전송, 게시 전에 확인을 받도록 안내받습니다.
- 모든 프로필이 보드를 읽을 수 있으므로 기본적으로 꺼져 있습니다. 비밀번호를 적지 마세요.
- 제거해도 메모는 삭제되지 않습니다.

<a id="upgrade"></a>
<a id="mac-linux"></a>

## macOS와 Linux(실험적)

기본 폴더에서 실행하세요.

```bash
bash mac-linux/dual-claude.sh add 2
```

`~/ClaudeProfiles`의 별도 데이터 폴더로 Claude를 열고 실행 아이콘을 만듭니다. 보드도 쓸 수 있습니다. 창, 색상 테두리, 로그인 도우미는 없습니다. 로그인할 때 다른 창이 열리면 기본 Claude를 완전히 종료하고 다른 계정으로 로그인한 다음 기본 Claude를 다시 여세요.

## 버전 1에서 업데이트

버전 1은 데이터 폴더를 `%LOCALAPPDATA%\Claude-Second`에 두었습니다. 로그인 상태를 유지하면서 옮기려면:

1. 두 번째 Claude 창을 닫습니다. 아이콘이 알림 영역에 남아 있으면 마우스 오른쪽 클릭 후 종료합니다.
2. 버전 2를 다운로드하고, `scripts`가 들어 있는 폴더에서 프로필을 복사합니다:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   `-ProfileName`으로 설치했다면 그 폴더 이름을 사용하세요. 스크립트는 실제 위치(패키지의 `LocalCache` 사본에 파일이 더 많으면 그곳)에서 복사하며, 이전 폴더는 절대 삭제하지 않습니다.
3. 버전 2를 설치합니다. 바로 가기가 교체됩니다:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   이전에 `-Name`을 사용했다면 같은 값을 붙이세요.
4. **Claude 2**를 엽니다. 여전히 로그인되어 있습니다.
5. 며칠 동안 문제없이 작동하면 이전 폴더 `%LOCALAPPDATA%\Claude-Second`와 그 사본 `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`를 삭제하세요.

## 첫 로그인

![Windows는 창을 착각합니다. Dual Claude가 바로잡습니다.](docs/images/sign-in.ko.webp)

1. 기본 브라우저에서 **claude.ai에서 로그아웃**합니다(나중에 다시 로그인하면 됩니다).
2. **Claude 2 - Login**을 엽니다. 최소화된 PowerShell 창이 감시를 시작하고, 두 번째 Claude 창이 열립니다.
3. **두 번째 Claude 창**에서 **Google로 계속하기**(Continue with Google)(또는 Apple)를 클릭합니다. 로그인 화면에 멈춰 있고 작업 표시줄에 자체 파란색 단추가 있는 창이 바로 그 창입니다.
4. 브라우저에서 두 번째 앱에 사용할 계정을 선택합니다.
5. 브라우저에 **"Claude을(를) 여시겠습니까?"**(Open Claude?)라는 창이 뜨면 확인합니다.
6. 몇 초 안에 두 번째 창에 로그인됩니다. 감시는 10분 후 자동으로 끝납니다.

그다음부터는 **Claude 2**만 열면 됩니다.

## 로그인이 안 될 때

두 로그를 확인하세요:

- `%TEMP%\claude-secondary-login.log`에 `Forwarded to the secondary instance: claude://login/google-auth`가 있어야 합니다.
- 바로 그다음 `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log`에 `[oauth] obtained new token`이 있어야 합니다.

흔한 원인:

- **"Forwarded" 줄이 없음:** 브라우저가 아직 claude.ai에 로그인되어 있거나(로그아웃 후 다시 시도), 10분간의 감시가 끝났습니다(**Claude 2 - Login**을 다시 여세요).
- **"Forwarded"는 있는데 토큰이 없음:** 링크가 오래된 것입니다. 로그인 링크는 약 30분간 유효하고 가장 최근 링크만 작동합니다. 두 번째 창에서 **Google로 계속하기**를 다시 클릭하고 로그인을 다시 진행하세요.

로그인 직후 `main.log`에 `AbortError` 줄이 나타날 수 있지만 무해합니다.

## 팁

- 추가 프로필은 항상 해당 바로 가기로 여세요. 바로 가기가 창에 자체 작업 표시줄 단추를 설정합니다. 다른 방법으로 열면 바로 가기로 다시 열 때까지 기본 앱과 단추를 공유합니다.
- 두 번째 창을 X로 닫아도 Claude는 알림 영역에서 계속 실행됩니다. **Claude 2**를 다시 열면 창이 돌아옵니다.
- 작업 표시줄에 고정하려면: 시작 → `Claude 2` 입력 → 마우스 오른쪽 클릭 → *작업 표시줄에 고정*(*Pin to taskbar*). Windows는 스크립트로 항목을 고정하는 것을 허용하지 않습니다.
- 전달기 로그는 `%TEMP%\claude-secondary-login.log`에 있습니다.

## 제거

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

`-RemoveProfile`을 추가하면 해당 계정의 로컬 데이터도 삭제됩니다(먼저 해당 창을 닫으세요). 설치할 때와 같은 `-Number`, `-Name`, `-DataDir`를 사용하세요.

## 제한 사항

- 버전 1은 Windows 11 컴퓨터 두 대(그중 한 대는 Insider Preview 빌드)에서 Google 로그인으로 테스트했으며, 두 대 모두 MSIX 설치 프로그램으로 Claude 데스크톱을 설치했습니다(`SignatureKind` `Developer`, 첫 번째 컴퓨터의 버전은 18.35363). 두 번째 컴퓨터에서는 이 README만 따라 새로 설치한 환경에서 정상 작동했습니다.
- 버전 2는 Windows 11과 MSIX 설치 프로그램의 Claude 데스크톱 19.9903.1이 설치된 컴퓨터 한 대에서 테스트했습니다: 프로필 2~11과 각 작업 표시줄 단추 및 아이콘, 프로필 2의 Windows-MCP, 그리고 새 폴더로 복사한 뒤에도 로그인 상태가 유지된 프로필. 로그인 전달기는 버전 2에서 다시 테스트하지 않았습니다. 데이터 폴더만 바뀌었습니다.
- 버전 2.1은 GitHub의 Windows 컴퓨터에서 Claude 앱 대체 프로그램으로 자동 테스트됩니다(바로 가기, 작업 표시줄 ID, 로그인 전달, 복사, 제거). 실제 로그인으로는 아직 테스트하지 않았습니다.
- 버전 2.2의 테두리도 같은 방식으로 테스트하며 실제 앱에서도 확인했습니다: Windows 11, Claude desktop 20.10192.1, 프로필 2.
- 버전 2.3의 보드: 설치는 같은 방식으로 테스트합니다. 실제 두 계정이 Windows-MCP 확장 프로그램을 사용하는 채팅에서 작업과 답변을 주고받았습니다(Windows 11, Claude desktop 20.10192.1). Claude Code 세션에서는 아직 테스트하지 않았습니다.
- 버전 2.4: 창과 선택 항목은 같은 방식으로 테스트하며, 창 모양은 Windows 11에서 직접 확인했습니다. ChatGPT 데스크톱 앱(26.1215, Codex로 전환)과 Codex CLI 0.160.1은 각각 Claude의 메모를 맡아 작업을 마치고 답변을 남겼습니다. Cursor와 다른 AI는 테스트하지 않았습니다.
- 버전 2.5: 새 기능은 모두 같은 방식으로 테스트합니다. 실제 PC(Windows 11)에서 확인한 것은 Claude Code 2.1.358의 새 메모 알림, 두 번째 AI의 확인(Codex CLI 0.180이 일부러 남긴 오류를 찾아냄), background-pills 설치와 제거, 두 개의 창, 첫 번째 옆에서 두 번째 ChatGPT 앱이 열리는 것까지, 두 PC 사이에서 양방향으로 주고받은 메모, 그리고 다른 계정이 불러온 복사된 채팅 199개입니다. 실제 데이터로 아직 시험하지 않은 것은 두 번째 ChatGPT 로그인, 실제 업데이트 후 다시 열기, 다른 계정에서 복사한 채팅을 이어 가기입니다. macOS와 Linux 스크립트는 앱의 대체 프로그램으로만 테스트했습니다.
- 추가 프로필의 Cowork는 테스트하지 않았습니다. 비슷한 프로젝트에 따르면 데이터 폴더가 `%APPDATA%` 바로 아래에 있어야 하며, 한 번에 한 프로필에서만 실행됩니다.
- Microsoft Store 패키지도 같은 방식으로 동작할 것으로 보이지만 테스트하지 않았습니다. Apple 로그인도 같은 경로를 거칠 것으로 보이지만 테스트하지 않았습니다.
- MSIX 패키지가 아닌 설치는 지원하지 않습니다.
- 기본 인스턴스와 추가 인스턴스는 로그인, 앱 설정, 확장 프로그램, MCP 서버가 서로 분리되어 있습니다. Claude Code 설정, 메모리, 기록은 `-SeparateCode`로 설치하지 않는 한 공유됩니다.
- Anthropic이 공식 계정 전환 기능을 내놓으면 그 기능을 사용하세요.

## 후원

시간을 아끼는 데 도움이 되었다면 [커피 한 잔 사 주세요 ☕](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time).

## 라이선스

[MIT](LICENSE)

테두리는 skippzz의 [claude-desktop-multi-account](https://github.com/skippzz/claude-desktop-multi-account)(MIT)를 바탕으로 만들었습니다.
