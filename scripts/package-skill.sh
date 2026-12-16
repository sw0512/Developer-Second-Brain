#!/usr/bin/env bash
#
# Package skills/second-brain as a zip for upload as a claude.ai custom skill
# (Settings → Capabilities → Skills). That is how sessions without this machine's ~/.claude —
# cloud sessions, claude.ai chat — get the skill. See docs/notion-setup.md.
#
# The zip includes notion-targets.json when it exists, because those sessions have no other way
# to learn the user's Notion database IDs. That file is personal and git-ignored; the zip is
# written to dist/, which is git-ignored too. Do not share the zip.
#
# Usage:  ./scripts/package-skill.sh        → dist/second-brain.zip

set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL_DIR="$REPO_ROOT/skills/second-brain"
OUT="$REPO_ROOT/dist/second-brain.zip"

if [ ! -f "$SKILL_DIR/notion-targets.json" ]; then
  echo "⚠️  skills/second-brain/notion-targets.json 이 없습니다."
  echo "   이대로 올리면 Notion 대상이 없어, 클라우드·채팅에서는 저장하지 못하고 초안만 보여줍니다."
  echo "   설정 방법: docs/notion-setup.md"
fi

mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"
# The archive's top level is the skill folder itself — the shape claude.ai expects.
(cd "$REPO_ROOT/skills" && zip -qr "$OUT" second-brain -x '*.DS_Store' 'second-brain/notion-targets.example.json')
echo "✅ $OUT"
unzip -l "$OUT" | tail -n +4 | awk 'NF>=4 {print "   " $4}' | grep -v '^   $' || true
