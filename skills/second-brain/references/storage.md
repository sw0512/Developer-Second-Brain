# Storage — Which backend a document goes to

This file is the **single place** that decides *where* an approved document is persisted. The
rest of the skill (detection, scoring, drafting, approval) never assumes a backend — it hands a
finished document to whichever backend this file selects (PROJECT_PRINCIPLES §7).

There are two backends. Each owns its own details:

| Backend | Details live in | Reachable from |
|---|---|---|
| **Notion** (primary, v0.3) | `notion-layout.md` | Any session with the Notion connector — local Claude Code, cloud sessions, claude.ai chat |
| **Local vault** (fallback) | `vault-layout.md` | Only a session running on the user's own machine |

## Choosing the backend

Decide **once, before the proposal** — the proposal must already name the destination, and the
approval the user gives is approval for *that* destination.

1. **Notion**, if both hold:
   - a Notion page-creation tool is available in this session (its name ends in
     `notion-create-pages`), and
   - `notion-targets.json` exists next to this skill's `SKILL.md` and maps the document's type
     to a data source (see `notion-layout.md`).
2. Otherwise the **local vault** — but only if this session can write to the user's own disk.
   A cloud or chat session cannot: its filesystem is not the user's and disappears with the
   session. There, do not write a file and call it saved. Show the finished draft in the reply
   and tell the user, in Korean, that it was not saved and why (no Notion connector, or no
   target configured for this type).

Never write to both. One document has one home; a second copy is a second source of truth that
will drift (§5, "one concept, one home").

If the user names a destination explicitly ("로컬에 저장해줘"), follow it, as long as that
backend is reachable.

## The 저장 위치 line in the proposal

The proposal (SKILL.md step 4) must show the destination in a form the approval guard can
match — the exact name that will be written:

- Notion: `Notion › <DB name> › "<exact page title>"`
  e.g. `Notion › 🐞 Troubleshooting › "JWT Refresh Token 재발급 시 401 무한루프 해결"`
- Local: the full path, e.g. `~/DeveloperSecondBrain/troubleshooting/2026-07-06-jwt-refresh-401-loop.md`

The title (or filename) written later must be **character-for-character** the one shown. If it
changes after approval — the user edits the title, say — show the new one and confirm again.
`hooks/guard-vault-write.sh` refuses a page or file whose name was not shown before the user's
last turn.

## If the chosen backend fails

If a Notion write fails (connector error, permission, schema mismatch), do **not** silently fall
back to the local vault — the user approved a different destination. Report the error in
Korean, and offer the local vault as an alternative that needs its own confirmation.

## After saving

Always tell the user where the document ended up: the Notion page link, or the file path.
