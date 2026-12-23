#!/usr/bin/env bash
#
# Regression tests for hooks/guard-vault-write.sh
#
# The guard enforces one rule: a NEW vault document (or Notion page, since v0.3 — the page title
# plays the filename's part) may be written only if its filename appeared
# in assistant TEXT before the most recent real user turn. Everything here tests that rule and
# the fail-open posture around it.
#
# Two asymmetries shape the case list, and both point the same way — most cases are denials:
#
#   * A wrong ALLOW writes a document the user never agreed to. That is the failure this hook
#     was built for (2026-08-04), so every way of faking an approval gets a case: assistant tool
#     inputs, tool results, and harness-authored user text.
#   * A wrong DENY only costs a turn — the model restates the path and asks. But a *crash* is
#     not a deny; it is an allow, because the guard fails open. So the malformed-input cases
#     assert allow, and they are asserting that nothing exploded on the way there.
#
# The last section replays the 2026-08-04 session that motivated the guard. Those transcripts are
# personal, so they are not committed and the document names here are placeholders — what is
# reproduced is the *shape* (which paths appeared in assistant text, and when), which is all the
# rule reads. The expectations are the measured results recorded in the ADR
# (adr/2026-08-07-vault-write-guard-strict-approval-rule.md), not guesses.
#
# Usage:  ./tests/vault-write-guard.sh          (exit 0 = all pass)

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK="$REPO_ROOT/hooks/guard-vault-write.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# A scratch vault, never the real one. The guard allows any file that already exists, so running
# against ~/DeveloperSecondBrain would mark every already-saved document "allow" and the suite
# would assert nothing.
VAULT="$TMP/vault"
mkdir -p "$VAULT/troubleshooting" "$VAULT/adr" "$VAULT/how-to"
export SECOND_BRAIN_VAULT="$VAULT"

pass=0
fail=0

ok()  { printf '  ✅ %-52s %s\n' "$1" "${2:-ok}"; pass=$((pass + 1)); }
bad() { printf '  ❌ %-52s %s\n' "$1" "${2:-}";   fail=$((fail + 1)); }

# transcript <file> <spec>...
#
# Each spec is <kind>:<payload>, in conversation order:
#   u:TEXT        a person typing
#   a:TEXT        assistant text (the only thing that can "show" a path)
#   tool:PATH     assistant tool_use with a file_path — deliberately NOT proof of showing
#   result:TEXT   a tool_result — role "user", but the harness talking
#   meta:TEXT     an injected note (isMeta), e.g. a skill preamble
#   side:TEXT     a subagent's user turn (isSidechain) — not this conversation's user
transcript() {
  local file="$1"; shift
  python3 - "$file" "$@" <<'PY'
import json, sys
path, specs = sys.argv[1], sys.argv[2:]
def entry(kind, payload):
    if kind == "u":
        return {"message": {"role": "user", "content": [{"type": "text", "text": payload}]}}
    if kind == "a":
        return {"message": {"role": "assistant", "content": [{"type": "text", "text": payload}]}}
    if kind == "tool":
        return {"message": {"role": "assistant", "content": [
            {"type": "tool_use", "name": "Write", "input": {"file_path": payload}}]}}
    if kind == "result":
        return {"message": {"role": "user", "content": [
            {"type": "tool_result", "content": payload}]}}
    if kind == "meta":
        return {"isMeta": True,
                "message": {"role": "user", "content": [{"type": "text", "text": payload}]}}
    if kind == "side":
        return {"isSidechain": True,
                "message": {"role": "user", "content": [{"type": "text", "text": payload}]}}
    raise SystemExit(f"unknown spec kind: {kind}")
with open(path, "w") as f:
    # Real transcripts interleave bookkeeping lines that carry no .message at all.
    f.write(json.dumps({"type": "summary", "summary": "session start"}) + "\n")
    for spec in specs:
        kind, _, payload = spec.partition(":")
        f.write(json.dumps(entry(kind, payload), ensure_ascii=False) + "\n")
PY
}

# payload <transcript> <file> [tool]
payload() {
  python3 -c 'import json,sys; print(json.dumps({"tool_name": sys.argv[1],
      "tool_input": {"file_path": sys.argv[2]}, "transcript_path": sys.argv[3]}))' \
    "${3:-Write}" "$2" "$1"
}

# check <expect: allow|deny> <label> <stdin-json>
# stderr counts as output: a guard that decides correctly but leaks to the terminal has still
# damaged the session.
check() {
  local expect="$1" label="$2" data="$3" out got
  out=$(printf '%s' "$data" | bash "$HOOK" 2>&1)
  got="allow"; [ -n "$out" ] && got="deny"
  if [ "$got" = "$expect" ]; then ok "$label" "$expect"
  else bad "$label" "expected $expect, got $got"; [ -n "$out" ] && printf '     %.150s\n' "$out"; fi
}

DOC="$VAULT/troubleshooting/2026-08-07-jwt-refresh-401-loop.md"
NAME="2026-08-07-jwt-refresh-401-loop.md"
PROPOSAL="기록할 만한 내용이 있습니다.

저장 위치: ~/DeveloperSecondBrain/troubleshooting/$NAME"

echo "vault write guard — a new document needs an approval turn"

echo
echo "  the rule"
transcript "$TMP/approved.jsonl" \
  "u:리프레시 토큰 401 무한루프 원인 찾았어" "a:원인은 만료 판정 순서였습니다" \
  "a:$PROPOSAL" "u:응 저장해줘"
check allow "proposal, then the user answers"           "$(payload "$TMP/approved.jsonl" "$DOC")"

transcript "$TMP/silent.jsonl" \
  "u:리프레시 토큰 401 무한루프 원인 찾았어" "a:원인은 만료 판정 순서였습니다" \
  "a:기록해두겠습니다"
check deny  "path never shown to the user"              "$(payload "$TMP/silent.jsonl" "$DOC")"

# The 2026-08-04 failure verbatim: the proposal and the write land in one turn, so the user never
# got a chance to answer between them.
transcript "$TMP/sameturn.jsonl" \
  "u:이거 해결됐네" "a:$PROPOSAL"
check deny  "declared and written in the same turn"      "$(payload "$TMP/sameturn.jsonl" "$DOC")"

transcript "$TMP/stale.jsonl" \
  "a:$PROPOSAL" "u:응 저장해줘" "u:아니 잠깐, 다른 얘기부터 하자"
check allow "approval still counts after later chatter"  "$(payload "$TMP/stale.jsonl" "$DOC")"

echo
echo "  what does not count as showing the path"
# Without this, a denied Write becomes the evidence that unlocks the retry, and the guard fires
# exactly once per session — ever.
transcript "$TMP/toolinput.jsonl" \
  "u:정리해줘" "tool:$DOC" "u:다시 해봐"
check deny  "assistant tool input is not 'shown'"        "$(payload "$TMP/toolinput.jsonl" "$DOC")"

transcript "$TMP/toolresult.jsonl" \
  "a:$PROPOSAL" "result:File created at $DOC"
check deny  "tool_result is not a user turn"             "$(payload "$TMP/toolresult.jsonl" "$DOC")"

transcript "$TMP/sidechain.jsonl" \
  "a:$PROPOSAL" "side:네 저장하세요"
check deny  "a subagent's user turn is not the user"     "$(payload "$TMP/sidechain.jsonl" "$DOC")"

echo
echo "  harness-authored user text is not approval"
# The sharpest case in the suite: Esc on the proposed write emits a plain user text block. Read
# naively it is a *rejection* being counted as consent.
transcript "$TMP/interrupt.jsonl" \
  "a:$PROPOSAL" "tool:$DOC" "u:[Request interrupted by user for tool use]"
check deny  "[Request interrupted] after the proposal"   "$(payload "$TMP/interrupt.jsonl" "$DOC")"

transcript "$TMP/interrupt2.jsonl" "a:$PROPOSAL" "u:[Request interrupted by user]"
check deny  "[Request interrupted by user]"              "$(payload "$TMP/interrupt2.jsonl" "$DOC")"

transcript "$TMP/slashonly.jsonl" \
  "a:$PROPOSAL" "u:<command-name>/model</command-name><local-command-stdout>Set model</local-command-stdout>"
check deny  "slash-command bookkeeping alone"            "$(payload "$TMP/slashonly.jsonl" "$DOC")"

transcript "$TMP/metanote.jsonl" "a:$PROPOSAL" "meta:Base directory for this skill: /x/y"
check deny  "injected note (isMeta)"                     "$(payload "$TMP/metanote.jsonl" "$DOC")"

transcript "$TMP/reminder.jsonl" \
  "a:$PROPOSAL" "u:<system-reminder>background context</system-reminder>"
check deny  "system-reminder only"                       "$(payload "$TMP/reminder.jsonl" "$DOC")"

# The other half of the same rule. A person's words ride in the SAME entry as the command
# bookkeeping, so dropping such entries wholesale would throw away real approvals.
transcript "$TMP/slashplus.jsonl" \
  "a:$PROPOSAL" "u:<command-name>/document</command-name>이거 저장해줘"
check allow "real words alongside a slash command"       "$(payload "$TMP/slashplus.jsonl" "$DOC")"

echo
echo "  scope — what the guard leaves alone"
EXISTING="$VAULT/adr/2026-08-07-already-here.md"
: > "$EXISTING"
transcript "$TMP/none.jsonl" "u:고쳐줘"
# SKILL.md step 6 edits the file it just wrote, in the same turn. Guarding existing files would
# make the documented workflow unrunnable.
check allow "existing file (self-review edit)"           "$(payload "$TMP/none.jsonl" "$EXISTING")"
check allow "path outside the vault"                     "$(payload "$TMP/none.jsonl" "$TMP/elsewhere/notes.md")"
check allow "a vault-shaped path outside it"             "$(payload "$TMP/none.jsonl" "${VAULT}-backup/x.md")"
check allow "non-write tool"                             "$(payload "$TMP/none.jsonl" "$DOC" Bash)"

echo
echo "  kill switches"
SECOND_BRAIN_GUARD_DISABLED=1 \
  check allow "SECOND_BRAIN_GUARD_DISABLED=1"            "$(payload "$TMP/silent.jsonl" "$DOC")"
# Silencing the suggestions must not silence the gate — one asks, the other enforces.
SECOND_BRAIN_HOOK_DISABLED=1 \
  check deny  "SECOND_BRAIN_HOOK_DISABLED does not apply" "$(payload "$TMP/silent.jsonl" "$DOC")"

echo
echo "  fail open — never make the vault unwritable"
check allow "missing transcript file"                    "$(payload "$TMP/gone.jsonl" "$DOC")"
check allow "empty object"                               '{}'
check allow "malformed json (no stderr leak)"            'not json at all'
check allow "empty stdin"                                ''
check allow "no file_path"                               '{"tool_name":"Write","transcript_path":"/nope"}'
printf 'not { json\n' > "$TMP/corrupt.jsonl"
check allow "corrupt transcript lines"                   "$(payload "$TMP/corrupt.jsonl" "$DOC")"

echo
echo "  output contract — the model is told, the user is not"
out=$(printf '%s' "$(payload "$TMP/silent.jsonl" "$DOC")" | bash "$HOOK" 2>/dev/null)
if printf '%s' "$out" | jq -e '.hookSpecificOutput.hookEventName == "PreToolUse"
                               and .hookSpecificOutput.permissionDecision == "deny"
                               and (.hookSpecificOutput.permissionDecisionReason | length > 0)' >/dev/null 2>&1
then ok "deny on PreToolUse with a reason"
else bad "deny on PreToolUse with a reason" "got: $(printf '%.120s' "$out")"; fi

# Same assertion as hook-gate.sh, same reason: `decision`/`reason`/`systemMessage` is the channel
# Claude Code renders on screen. The v0.4 design was correct and unusable because of it.
if printf '%s' "$out" | jq -e 'has("decision") or has("reason") or has("systemMessage")' >/dev/null 2>&1
then bad "no user-visible channel emitted" "decision/reason/systemMessage present"
else ok "no user-visible channel emitted"; fi

# The reason has to name the file and point at the step to go back to, or the model cannot act on
# it — a deny it does not understand becomes a retry loop.
if printf '%s' "$out" | jq -e --arg n "$NAME" \
     '.hookSpecificOutput.permissionDecisionReason | contains($n) and contains("step 4")' >/dev/null 2>&1
then ok "reason names the file and the next step"
else bad "reason names the file and the next step"; fi

echo
echo "  replay — the 2026-08-04 session, rebuilt (expectations from the ADR)"
# Two documents from one approval. The proposal named only the how-to path; the troubleshooting
# filename first appeared in assistant text *after* it had been written. The user approved
# without ever seeing where the second document was going — the guard denying it is the rule
# working, not a false positive. See the ADR's 후보 A vs B.
FIRST="$VAULT/how-to/2026-08-04-first-doc.md"
SECOND="$VAULT/troubleshooting/2026-08-04-second-doc.md"
transcript "$TMP/replay.jsonl" \
  "u:이거 다 끝났다" \
  "a:저장 위치: ~/DeveloperSecondBrain/how-to/2026-08-04-first-doc.md" \
  "u:분리하면 총 3개인 건가?" "a:2개입니다" "u:아 그러면 2개로 해줘"
check allow "1551 — how-to, path was in the proposal"    "$(payload "$TMP/replay.jsonl" "$FIRST")"
check deny  "1564 — second doc, path never shown"        "$(payload "$TMP/replay.jsonl" "$SECOND")"

# The case the guard exists for: an approval with no path in sight anywhere.
THIRD="$VAULT/how-to/2026-08-04-third-doc.md"
transcript "$TMP/replay2.jsonl" \
  "u:아까 그 얘기도 있었지" "a:세 건이 후보입니다" "u:세 번째 건 바로 저장해줘"
check deny  "1970 — approved, but no path was restated"  "$(payload "$TMP/replay2.jsonl" "$THIRD")"

echo
echo "  notion backend (v0.3) — same rule, the page title is the name"
TS_DS="aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee"
OTHER_DS="11111111-2222-3333-4444-555555555555"
cat > "$TMP/targets.json" <<JSON
{"types": {"troubleshooting": {"data_source_id": "collection://$TS_DS"}}}
JSON
export SECOND_BRAIN_NOTION_TARGETS="$TMP/targets.json"
NT_TOOL="mcp__notion-server__notion-create-pages"
TITLE="JWT Refresh Token 재발급 시 401 무한루프 해결"
TITLE2="Redis를 Refresh Token 저장소로 선택"

# npayload <transcript> <data_source_id> <title>...
npayload() {
  python3 -c 'import json,sys
t, ds, tool, titles = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
print(json.dumps({"tool_name": tool, "transcript_path": t,
  "tool_input": {"parent": {"type": "data_source_id", "data_source_id": ds},
                 "pages": [{"properties": {"Title": x}, "content": "본문"} for x in titles]}},
  ensure_ascii=False))' "$1" "$2" "$NT_TOOL" "${@:3}"
}
NPROPOSAL="📌 기록할 가치가 있어 보여요.

  저장 위치:  Notion › 🐞 Troubleshooting › \"$TITLE\""

transcript "$TMP/n-approved.jsonl" "u:원인 찾았다" "a:$NPROPOSAL" "u:응 저장해"
check allow "notion: title proposed, then the user answers" "$(npayload "$TMP/n-approved.jsonl" "$TS_DS" "$TITLE")"
check allow "notion: dashed/undashed/collection:// ids match" "$(npayload "$TMP/n-approved.jsonl" "collection://${TS_DS//-/}" "$TITLE")"

transcript "$TMP/n-sameturn.jsonl" "u:원인 찾았다" "a:$NPROPOSAL"
check deny  "notion: proposed and created in one turn"    "$(npayload "$TMP/n-sameturn.jsonl" "$TS_DS" "$TITLE")"

transcript "$TMP/n-silent.jsonl" "u:원인 찾았다" "a:Notion에 기록해두겠습니다" "u:ㅇㅋ"
check deny  "notion: title never shown"                   "$(npayload "$TMP/n-silent.jsonl" "$TS_DS" "$TITLE")"

transcript "$TMP/n-interrupt.jsonl" "a:$NPROPOSAL" "u:[Request interrupted by user for tool use]"
check deny  "notion: Esc on the create is not approval"   "$(npayload "$TMP/n-interrupt.jsonl" "$TS_DS" "$TITLE")"

# A batch (the migration path) passes only if every title was in the proposal.
check deny  "notion: batch with one unshown title"        "$(npayload "$TMP/n-approved.jsonl" "$TS_DS" "$TITLE" "$TITLE2")"
transcript "$TMP/n-batch.jsonl" "a:이관 목록: 1. $TITLE 2. $TITLE2" "u:전부 올려줘"
check allow "notion: batch, every title shown"            "$(npayload "$TMP/n-batch.jsonl" "$TS_DS" "$TITLE" "$TITLE2")"

# An empty title can never have been proposed by name — and "" is a substring of everything,
# so without the explicit guard it would match any assistant text at all.
check deny  "notion: page without a Title"                "$(npayload "$TMP/n-approved.jsonl" "$TS_DS" "")"

check allow "notion: page in a non-target database"       "$(npayload "$TMP/n-silent.jsonl" "$OTHER_DS" "$TITLE")"
SECOND_BRAIN_NOTION_TARGETS="$TMP/missing.json" \
  check allow "notion: no targets config (fail open)"     "$(npayload "$TMP/n-silent.jsonl" "$TS_DS" "$TITLE")"
NT_TOOL="mcp__notion-server__notion-update-page"
check allow "notion: update (self-review) is not guarded" "$(npayload "$TMP/n-silent.jsonl" "$TS_DS" "$TITLE")"
NT_TOOL="mcp__notion-server__notion-create-pages"
SECOND_BRAIN_GUARD_DISABLED=1 \
  check allow "notion: SECOND_BRAIN_GUARD_DISABLED=1"     "$(npayload "$TMP/n-silent.jsonl" "$TS_DS" "$TITLE")"

printf '%s\n' '{"type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"응"}]}}' \
  '{"type":"event_msg","payload":{"type":"agent_message","message":"기록할까요?"}}' > "$TMP/n-codex.jsonl"
check allow "notion: unknown (Codex) transcript schema"   "$(npayload "$TMP/n-codex.jsonl" "$TS_DS" "$TITLE")"

out=$(printf '%s' "$(npayload "$TMP/n-silent.jsonl" "$TS_DS" "$TITLE")" | bash "$HOOK" 2>/dev/null)
if printf '%s' "$out" | jq -e --arg n "$TITLE" \
     '.hookSpecificOutput.permissionDecisionReason | contains($n) and contains("step 4")' >/dev/null 2>&1
then ok "notion: reason names the title and the next step"
else bad "notion: reason names the title and the next step" "got: $(printf '%.120s' "$out")"; fi

echo
echo "  publishing (v0.4.5) — the review of this page must have been shown and answered"
PAGE="43837e6b-127e-81d9-a2da-cac4b19d3336"
PURL="https://app.notion.com/p/${PAGE//-/}"
# upayload <transcript> <page_id> <properties-json>
upayload() {
  python3 -c 'import json,sys; print(json.dumps({"tool_name":"mcp__Notion__notion-update-page",
    "transcript_path":sys.argv[1],"tool_input":{"page_id":sys.argv[2],"command":"update_properties",
    "properties":json.loads(sys.argv[3])}}))' "$@"
}
ON='{"Publish":"__YES__"}'
REPORT="📋 공개 검토: 제목
$PURL
판정: ✅ 공개 가능"
transcript "$TMP/p-ok.jsonl" "u:이 글 올려도 돼?" "a:$REPORT" "u:응 올려"
check allow "publish: review shown, then the user answers" "$(upayload "$TMP/p-ok.jsonl" "$PAGE" "$ON")"
check allow "publish: page given as a URL"                "$(upayload "$TMP/p-ok.jsonl" "$PURL?pvs=4" "$ON")"
transcript "$TMP/p-same.jsonl" "u:이 글 올려줘" "a:$REPORT"
check deny  "publish: reviewed and published in one turn" "$(upayload "$TMP/p-same.jsonl" "$PAGE" "$ON")"
transcript "$TMP/p-link.jsonl" "a:이 글 공개할까요? $PURL" "u:응"
check deny  "publish: link shown but no review"           "$(upayload "$TMP/p-link.jsonl" "$PAGE" "$ON")"
check deny  "publish: another page's review"              "$(upayload "$TMP/p-ok.jsonl" "43737e6b127e817da1b6ce7fb40cf78a" "$ON")"
transcript "$TMP/p-none.jsonl" "u:정리해줘"
check allow "publish: turning Publish off"                "$(upayload "$TMP/p-none.jsonl" "$PAGE" '{"Publish":"__NO__"}')"
check allow "publish: unrelated property"                 "$(upayload "$TMP/p-none.jsonl" "$PAGE" '{"Status":"Resolved"}')"
SECOND_BRAIN_NOTION_TARGETS="$TMP/missing.json" \
  check allow "publish: no targets config (fail open)"    "$(upayload "$TMP/p-none.jsonl" "$PAGE" "$ON")"
python3 - "$TMP/p-thread.jsonl" "$REPORT" <<'PY'
import json, sys
m = lambda role, c: json.dumps({"message": {"role": role, "content": [c]}}, ensure_ascii=False)
open(sys.argv[1], "w").write("\n".join([
    m("assistant", {"type": "tool_use", "name": "mcp__hearthbot__post_message", "input": {"text": sys.argv[2]}}),
    m("user", {"type": "tool_result", "content": "ok"}),
    m("user", {"type": "text", "text": "응 올려"})]) + "\n")
PY
check allow "publish: review sent by a thread message tool" "$(upayload "$TMP/p-thread.jsonl" "$PAGE" "$ON")"
born=$(npayload "$TMP/n-approved.jsonl" "$TS_DS" "$TITLE" | jq -c '.tool_input.pages[0].properties.Publish = "__YES__"')
check deny  "publish: page created already public"        "$born"

echo
echo "── $pass passed, $fail failed"
[ "$fail" -eq 0 ]
