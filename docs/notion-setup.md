# Notion 저장소 설정 (v0.3)

v0.3부터 문서는 **Notion에 먼저** 저장되고, Notion을 쓸 수 없을 때만 로컬 vault
(`~/DeveloperSecondBrain/`)에 저장됩니다. 어느 쪽에 저장할지는 제안 단계에서 이미 정해져
`저장 위치` 줄에 표시되고, 사용자는 그 위치를 보고 승인합니다. 규칙의 원본은
[`references/storage.md`](../skills/second-brain/references/storage.md)입니다.

Notion을 기본 저장소로 둔 이유는 **닿을 수 있는 곳이 더 많아서**입니다. 로컬 vault는 이
컴퓨터에서 도는 세션만 쓸 수 있지만, Notion은 커넥터만 있으면 클라우드 세션과 claude.ai
채팅에서도 쓸 수 있습니다 ([backlog.md §2](backlog.md)).

## 1. 대상 DB 준비

문서 유형마다 Notion DB가 하나씩 필요합니다. 각 DB는 제목 속성 이름이 **`Title`**이어야
하고, 나머지 속성은
[`notion-layout.md`의 Properties 표](../skills/second-brain/references/notion-layout.md#properties)를
따릅니다. 선택지 옵션은 자유롭게 정해도 되고, 스킬은 **이미 있는 옵션만** 씁니다.

유형에 대응하는 DB가 없으면 그 유형만 로컬 vault로 갑니다.

## 2. `notion-targets.json` 작성

```bash
cp skills/second-brain/notion-targets.example.json skills/second-brain/notion-targets.json
```

각 `data_source_id`를 자기 DB의 `collection://…` 주소로 바꿉니다. Notion 커넥터가 있는
Claude 세션에서 "이 DB의 data source 주소 알려줘"라고 물으면 확인할 수 있습니다.

이 파일은 개인 워크스페이스 ID라 **git에 올라가지 않습니다** (`.gitignore`). 승인 가드
(`hooks/guard-vault-write.sh`)도 이 파일로 "이 스킬의 DB"를 판별하므로, 여기 없는 DB에
페이지를 만드는 일에는 관여하지 않습니다.

## 3. 어디서 쓰나

| 환경 | 스킬 | Notion 저장 | 승인 가드 훅 |
|---|---|---|---|
| 이 컴퓨터의 Claude Code (플러그인 또는 심링크 설치) | ✅ | ✅ (Notion 커넥터 필요) | ✅ |
| 클라우드 세션, claude.ai 채팅 | 업로드 필요 ↓ | ✅ (Notion 커넥터 필요) | ❌ — 스킬 지침으로만 지킴 |

클라우드·채팅에서 쓰려면 스킬을 계정에 올립니다.

```bash
./scripts/package-skill.sh      # → dist/second-brain.zip (notion-targets.json 포함)
```

claude.ai 설정의 스킬(Skills) 메뉴에서 `dist/second-brain.zip`을 커스텀 스킬로 업로드합니다. 이 zip에는
개인 DB ID가 들어 있으니 공유하지 마세요.

> **확인 안 된 것:** claude.ai에 올린 커스텀 스킬이 클라우드 Code 세션에서도 보이는지는
> 아직 직접 확인하지 못했습니다. 보이지 않으면 스킬 없이 기록을 요청하는 프롬프트로
> 대신합니다.

## 4. 기존 로컬 문서 옮기기

`~/DeveloperSecondBrain/`에 이미 있는 문서는 이 컴퓨터의 Claude Code 세션에서
"vault 문서를 Notion으로 옮겨줘"라고 요청하면 됩니다. 규칙은
[`notion-layout.md`의 "Importing an existing local document"](../skills/second-brain/references/notion-layout.md#importing-an-existing-local-document)에
있습니다. 다시 판단하지 않고 그대로 옮기며, 만들 페이지 제목 목록을 먼저 보여주고 승인을
받은 뒤에만 올립니다. 원본 파일은 지우지 않습니다.
