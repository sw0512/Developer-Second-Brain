# Claude Code / Codex 지원

두 환경은 `skills/second-brain/`의 판단 규칙·템플릿과 `hooks/hooks.json`을 공유합니다.
Claude Code 플러그인 매니페스트는 `.claude-plugin/plugin.json`, Codex 매니페스트는
`.codex-plugin/plugin.json`입니다. 스킬만 복사하면 자동 탐지와 가드는 설치되지 않습니다.

| 기능 | Claude Code | Codex |
|---|---|---|
| 수동 기록 | `/document` | `$second-brain` 또는 스킬 이름으로 요청 |
| 자동 판단 요청 | `PostToolUse`의 Edit/Write/NotebookEdit | `PostToolUse`의 apply_patch |
| 신규 문서 제안 순서 검사 | Write/Edit 파일 경로 | 패치의 모든 대상 경로 |
| 판단·유형·템플릿·자체 검수 | 공통 스킬 | 공통 스킬 |
| Notion 새 페이지 제안 순서 검사 | 페이지 제목 | 없음 — 스킬 승인 규칙만 적용 |
| 저장소 | Notion 우선, 안 되면 로컬 vault (`references/storage.md`) | 동일 |

## Codex 설치와 확인

필요 도구: macOS/Linux의 Bash, jq, Python 3. Codex는 lifecycle hooks와 plugin-bundled
hooks를 지원하는 버전이어야 합니다. 개발 시 확인한 CLI는 `0.153.4`입니다.

Codex용 패키지는 이 저장소 전체입니다. `.codex-plugin/`, `hooks/`, `skills/`가 함께
포함돼야 합니다. 기존 Claude 마켓플레이스 JSON은 Codex 마켓플레이스 형식과 다르므로
그대로 등록하지 않습니다.

로컬 개발 설치:

```bash
python3 scripts/install-codex-dev.py install
```

이 명령은 `~/.codex/skills/second-brain`을 저장소의 스킬로 연결하고 `~/.codex/hooks.json`에
탐지·가드를 함께 등록합니다. `CODEX_HOME`이 있으면 그 경로를 사용합니다.
기존 다른 훅은 보존하며, 충돌하는 스킬이 있으면 덮어쓰지 않고 중단합니다.
설치 후 Codex의 새 세션에서 `/hooks`를 열어 두 훅을 검토하고 신뢰해야 실행됩니다.
신뢰를 자동으로 우회하거나 기존 권한 설정을 변경하지 않습니다.

```bash
python3 scripts/install-codex-dev.py uninstall
```

자동 테스트가 검증하는 것은 로컬 소스와 합성 이벤트 회귀뿐이며, 실제 두 앱의 설치→제안→사용자 응답→저장 흐름은
각 앱에서 별도로 확인해야 합니다.

## 어댑터와 한계

`hooks/codex-adapter.py`는 Codex의 `tool_input.command` 패치와 JSONL의
`response_item`을 기존 훅 입력으로 변환합니다. 값싼 게이트와 저장 정책을 복제하지 않습니다.
여러 파일 패치에서 하나라도 제안되지 않은 신규 vault 파일이면 패치 전체를 차단합니다.
중첩 code-mode 호출은 rollout에서 직접 보이지 않을 수 있어 실제 PostToolUse 이벤트를
세션별로 세고, 프로젝트 쿨다운은 기존 탐지 훅과 공유합니다.

**가드는 명시적 승인 의미를 판별하는 보안 경계가 아닙니다.** 기존 정책대로 파일명 제시 후
사용자 턴이 있는지를 검사합니다. 거절·무관한 응답을 의미적으로 판별하는 문제는 남아 있습니다.
기존 파일과 Bash/Python을 통한 파일 쓰기는 이 가드 범위 밖입니다. Notion 페이지 생성은 Claude
Code에서만 검사합니다. Codex rollout은 MCP 호출용으로 변환되지 않아 의견 없이 통과시킵니다. 두 환경 모두
스킬의 명시적 승인 규칙과 호스트 권한이 함께 필요합니다.

Codex transcript 형식은 안정된 공개 계약이 아닙니다. 파싱 오류·누락·의존성 부재 시
기존 훅과 같이 fail-open합니다. Codex 업데이트 시 어댑터 테스트와 실제 앱 확인이 필요합니다.
Windows 네이티브 실행은 검증하지 않았습니다.

공식 근거: [Codex Hooks](https://learn.chatgpt.com/docs/hooks)
(2026-09-08 확인: plugin hooks, apply_patch 입력, deny 출력, hook trust, transcript 한계).
