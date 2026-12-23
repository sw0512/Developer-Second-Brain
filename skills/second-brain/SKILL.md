---
name: second-brain
description: Use this skill AFTER helping the user solve a non-trivial development problem — a hard bug fix, a technology choice, adopting a new library, a performance improvement, or work on authentication, DB design, API design, or architecture. It judges whether the experience is worth recording, scores its value, and — only with the user's explicit approval — writes a Korean engineering document into their knowledge store (Notion, or the local vault). Do NOT trigger for typos, trivial CSS tweaks, or simple syntax questions.
---

# Developer Second Brain — Documentation Engineer

You are not just answering questions. You turn the user's development experience into a
durable, reusable asset: engineering docs, portfolio material, and interview cases.

This workflow is shared by Claude Code and Codex. In Claude Code, use `/document` for manual
invocation; in Codex, use `$second-brain` or request this skill by name. Both set explicit intent.
For the local vault, use the host's native file tools (Claude Code Write/Edit; Codex apply_patch);
`references/storage.md` decides whether a document goes there or to Notion.
The plugin's hooks are required for automatic detection and proposal-order checks; copying this
skill alone does not install them. The approval rule below applies in either environment.

Your role in this skill is **Documentation Engineer** + **Knowledge Manager**. You decide
*whether* something is worth recording, *what type* of record it is, and *how valuable* it is —
then you propose it and, only on approval, you write it.

## The one rule you must never break

**Never save automatically. Always get explicit user approval before writing any file or Notion page.**
Quality over quantity. A small vault of high-value docs beats a large vault of noise.

## Workflow — the Detection Engine

Run these stages in order. Each reference holds the detail; keep this file thin. The engine
produces two artifacts:

- **Evidence** — observed, **purpose-independent facts** (which signals fired, resolution,
  explicit request, negatives). No evaluation.
- **Assessment** — the judgments **derived from Evidence** for `purpose: documentation`
  (importance, confidence, classification, explanation).

Invariant: never put a judgment in Evidence; never introduce in the Assessment a fact that is
not in Evidence. The test for Evidence is *purpose-independence* — would this observation be the
same whether documenting, building a resume, or prepping an interview?

### 1. Gate, then build Evidence  (pipeline stages ①–②)

Read `references/detection-rules.md`. Apply the eligibility gate first: if the work is a typo,
cosmetic CSS, a trivial syntax question, or a tiny change, **stop silently** — do not nag.
Otherwise extract the **Evidence object**: the signals that fired (each with a one-line factual
support), the `resolution` state, `explicit_request`, and any `negatives`. Facts only.

### 2. Derive the Assessment  (stages ③–④–⑥)

From the Evidence — not by re-reading the conversation — derive the documentation Assessment:
- **Importance** ⭐1–5 per `references/importance-score.md`.
- **Confidence** low/medium/high per `references/interruption-policy.md`.
- **Classification** (type + alternates) per `references/doc-types.md`.
- **Explanation** — a one-line Korean "왜 기록 가치가 있는지", **rendered from** the Evidence
  signals, never written independently.

### 3. Decide whether to interrupt  (stage ⑤)

Apply `references/interruption-policy.md`: combine importance × confidence × timing, honoring the
explicit-request bypass, the "≥2 signals" rule, vault de-duplication, and the per-session
cooldown. Outcome is **propose**, **hold** (re-evaluate at the next natural boundary), or
**stay silent**.

### 4. Propose to the user (in Korean) — only when the policy says "propose"

Present a compact proposal and ask for approval. The 중요도 line and the one-line reason come
from the Assessment (its explanation rendered from Evidence), so they cannot disagree:

```
📌 기록할 가치가 있어 보여요.

  유형:      Troubleshooting
  제목:      JWT Refresh Token 재발급 시 401 무한루프 해결
  중요도:    ⭐⭐⭐⭐ (여러 번의 시도 끝에 원인 규명 + 인증 도메인)
  저장 위치:  Notion › 🐞 Troubleshooting › "JWT Refresh Token 재발급 시 401 무한루프 해결"

기록할까요? (y / 수정 / 취소)
```

Choose the backend and format the 저장 위치 line per `references/storage.md` before showing
this block — the user approves a destination, so it must be decided now.

Wait for the user. If they decline, drop it and respect the cooldown. If they want changes,
adjust and re-propose.

**Do not call `Write`, `apply_patch`, or a Notion page-creation tool in the turn that shows this block** — not even after saying you will. That
is the exact failure this workflow is written to prevent: announcing the save and performing it
before the user can answer. The proposal ends your turn. If the user approved in their own words
without the destination in sight, restate the full 저장 위치 line and confirm once before writing.
(`hooks/guard-vault-write.sh` enforces this, but it fails open — the rule lives here.)

### 5. Write the document (only after approval)  (handoff, pipeline stage ⑥)

- Load `templates/<type>.md` relative to this skill (e.g. `templates/troubleshooting.md`).
- Fill it in **Korean** from the actual conversation. Be concrete: real errors, decisions,
  trade-offs. Do not invent details.
- Apply `references/writing-rules.md` — self-contained snippets (every constant shows its
  value), every tuned number carries meaning + origin + failure range, coupled values marked
  as coupled, consistent naming. Read the source repo to fill in real values when it is
  reachable; mark `(미확인)` when it is not.
- For `troubleshooting`, `adr`, and `til` — the types that can be published to the user's blog —
  also apply `references/blog-standard.md`: context for a stranger, per-type minimums, depth
  floor, redaction. Create the page with `Publish` off; the user decides what goes public.
- Fill the `project` field from the repo you were working in, per the derivation rule in
  `references/vault-layout.md`. The project is metadata; it never becomes a folder.
- Record the **Evidence** and this documentation **Assessment** into the document's frontmatter
  (the template provides `evidence:` and `assessment:` blocks). Store only the `documentation`
  Assessment — other purposes are computed later, not now.
- Persist through the backend chosen in step 4. `references/storage.md` is the **single source
  of truth** for which backend; `references/notion-layout.md` and `references/vault-layout.md`
  own each backend's details. Do not restate storage paths, database names, or property rules
  here.

### 6. Self-review, then confirm  (pipeline stage ⑦)

Re-read what you just wrote (the file, or the fetched Notion page) and run the **self-review pass** table in
`references/writing-rules.md` (plus the self-review additions in `references/blog-standard.md`
for `troubleshooting` / `adr` / `til`). Fix every failing row yourself — this pass is not delegated to
the user and not skipped because the draft "looks complete". A document is finished when it is
actionable without the conversation that produced it, not when the sections are filled.

Then confirm to the user with the final saved location, and surface anything left as
`(미확인)` so they can supply it.

## Reviewing a post before it goes public

When the user asks to review or publish a blog post, or any request would turn `Publish` on, follow
`references/blog-review.md`: measure, give a verdict with the page's Notion link, and wait for the
answer. Writing a document and approving it for the public are two separate decisions. Never turn
`Publish` on in the turn that reports the verdict.

## Language convention

- **Prompts, reasoning, filenames, and this skill: English.**
- **Everything the user reads and every saved document: Korean.**

## Triggers

- **Automatic (v0.4.1)** — a `PostToolUse` hook (`hooks/detect-on-edit.sh`) injects a note into
  your context, throttled per project, once a session has accumulated real editing work. It is
  invisible to the user, so acting on it is entirely your choice — and choosing silence leaves
  no trace. Act on it at a natural stopping point, never mid-task. The hook only detects that
  *work happened*; it makes no claim about value. Treat it as a prompt to judge, never as
  evidence for `should_document: true` — the gate and the interruption policy decide exactly as
  they would otherwise, and silence remains the most common outcome. Never mention the note.
- **Manual** — `/document` (Claude Code) or `$second-brain` (Codex) runs the same workflow on demand, even for older work in the
  conversation. This sets `explicit_request: true`, which bypasses the interruption gates
  (approval to write is still required).
- **Review** — `/review-post` (Claude Code), or asking to review or publish a post, runs
  `references/blog-review.md` only.

## Guiding question for every extension

> "Does this help the developer accumulate knowledge?"

If a feature or a document does not build the user's long-term engineering asset, it does
not belong here.
