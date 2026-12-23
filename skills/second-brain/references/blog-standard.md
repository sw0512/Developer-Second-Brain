# Blog standard — writing a document that can go public

`writing-rules.md` makes a document **reusable by the user**. This file makes it **readable by a
stranger** — a reviewer or interviewer who opens the post on the portfolio blog
(sw0512.github.io) with no access to the repo, the conversation, or the user.

It applies to every `troubleshooting`, `adr`, and `til` document, because only those three
types have a `Publish` checkbox and can be synced to the site. Other types follow
`writing-rules.md` only.

The reference for "good" is the existing 오늘의 터 / 마디 posts (for example *로그인 통통 공 바운스
인트로* and *ADR: 위치를 지역명이 아니라 좌표로 보낸다*). The failure this file exists to prevent:
posts that are only a 500–1,300 character summary — a conclusion with no code, no attempts,
and no numbers.

The test:

> **Could a stranger who never saw this project re-explain the problem, the decision, and the
> numbers in an interview, using only this post?**

---

## B1. Open with context a stranger needs

Start the body (right after the `태그:` line) with a one- or two-sentence blockquote: what the
product or system is, and what this post is about. Do not assume the reader knows the project
name.

> 오늘의 터 로그인 진입 시, 파란 공이 화면 밖에서 날아들어 로고의 "오" 글자에 통통 튄 뒤
> 폭발하며 로그인 화면으로 전환되는 인트로 애니메이션.

## B2. Required sections by type

The template headings stay. Inside them, these are the minimums.

**troubleshooting**
- 🐞 문제 — the symptom as a user or developer saw it, plus the original code, log, or error
  that showed it. Not "it didn't work".
- 🔍 원인 — the root cause(s), numbered when there is more than one, each with the reason
  *why* it caused the symptom.
- 🛠 시도한 것들 — every attempt, each with **what was tried → what happened → why it was
  not enough**. Usually two or more; if the first attempt worked, say so and say what made the
  cause findable. When two or more approaches were compared, a comparison table.
- ✅ 최종 해결 — a constants block and a logic block (R1), then `### 이 숫자들은 어떻게
  정했나` for every tuned value (R2, R3).
- Side traps found along the way (if any), each with its one-line fix.
- 💡 배운 점 — lessons phrased so they transfer to a **different** project, not a restatement
  of the fix.
- 🎤 면접 활용 포인트 — 2–3 likely questions, each with the core of the answer.

**adr**
- 📌 배경 — the concrete evidence that forced a decision (code read, response observed,
  measurement), not just "we needed X".
- 🔀 후보들 — at least three candidates in a table, including the one that was rejected for
  being the easy option.
- ⚖️ Trade-off — split into **얻은 것 / 포기한 것 / 남은 구멍**. A decision with no cost
  listed is not finished.
- 📈 결과 — before/after numbers, or `(미확인)` with the reason it was not measured.
- ⚙️ 확정한 설정값 — a table with columns **값 · 의미 · 정한 근거 · 물린 관계**.
- 🎤 면접 활용 포인트 — as above.

**til**
- The thing learned, **why it works that way** (the mechanism, not only the rule), a real
  example from the project with values, and the trap it avoids. A TIL may be short, but never
  a single sentence.

## B3. Depth floor

Length is a result, not a target — but it is a reliable smell test. Measured on the body
only (no metadata toggle):

| Type | Expected | Below this, self-review must find a reason |
|---|---|---|
| troubleshooting | 4,000–8,000자 | 3,000자 |
| adr | 3,500–7,000자 | 2,500자 |
| til | 1,200–3,000자 | 800자 |

The floor also blocks publishing: the site's sync skips a post under it (`blog-review.md`).

When a document falls under the floor, the cause is almost always one of: no code, no failed
attempts, no number rationale, no trade-off. Add the missing part from the conversation or the
source repo.

**Never pad.** If the material genuinely is not there, do not invent it (R5). Instead, either
mark the gap `(미확인)` and list it when confirming the save, or tell the user the post is not
ready to publish and leave `Publish` off.

## B4. Evidence and numbers

- Every performance or accuracy claim shows **before → after** and the conditions it was
  measured under (data, sample count, hardware, run count). A single headline percentage
  without its baseline is not allowed.
- For research or experiment posts, include a small table of the experiment setup
  (dataset, views, iterations, metric) next to the result.
- Say how a number was obtained: measured, computed, read from the server, or tuned by eye.

## B5. Redaction — nothing private goes public

Before a document can be marked publishable, the body and the metadata toggle must not
contain:

- Local absolute paths (`/Users/<name>/…`, `C:\Users\…`, `/home/<name>/…`) — write the path
  relative to the repo root instead.
- Hostnames, IPs, ports, or SSH targets of private machines (lab or department servers,
  clusters).
- Tokens, keys, cookies, session or account IDs, email addresses, phone numbers.
- Real people's names other than the user, and private repo or shared-link URLs.
- Unpublished research results or data the user has not cleared for release — **ask** before
  publishing these; do not decide alone.
- Internal-only references a stranger cannot open: `[[wikilinks]]`, vault file names
  (`how-to/2026-08-04-….md`), local file names (`fusion_negative_results.md`), bare issue/PR
  numbers (`#96`), `.claude/` paths. Replace each with a public link, a link to another public
  post, or one sentence explaining what it was.

## B6. Voice and title

- Korean, plain declarative (`~다`), first-person engineering narrative. Lead each section
  with its conclusion, then the detail.
- Title: `<현상 또는 결정> — <핵심 원인 또는 해법>`. A reader should know the answer from the
  title alone. (예: `동시에 터진 401이 서로의 리프레시 토큰을 죽인다 — 단일 비행 + 낡은 토큰 판별`)
- Write a narrative, not a report. A list of hedged findings ("…로 확대하지 않았다", "…의 증거가
  아니다") without the story of what was tried and why reads as an audit log. Keep the caveats,
  but put them after the explanation, not instead of it.
- Bold only the sentence a skimming reader must not miss; at most one or two per section.

## B7. What stays private

Do not propose `Publish` for a document when:

- `Status` is `Investigating`/`Open`, or the root cause is still a guess — publish once it is
  confirmed, or reframe it as an honest "아직 모르는 것" post the user explicitly wants.
- It is a pre-standard note (template headings missing, no `태그:` line, no metadata toggle)
  that has not been rewritten.
- The only content is a one-line fix with no attempts or reasoning — keep it private or fold it
  into a larger post.

## B8. Publish is the user's call

- Always create the page with `Publish` **off**.
- After the self-review passes B1–B7, say in the confirmation whether the document **meets the
  blog standard** (and if not, which rows fail). The user ticks `Publish` themselves.
- Never turn `Publish` on without the user's explicit approval for that specific document, given
  after they saw its review verdict (`blog-review.md`). This includes batches and older pages.

---

## Self-review additions (run with the table in `writing-rules.md`)

| # | Check | Fails when |
|---|-------|-----------|
| 8 | Context blockquote at the top | the first line assumes the reader knows the project |
| 9 | Type minimums from B2 are present | e.g. no attempts section, ADR with no 포기한 것 |
| 10 | Depth floor from B3 | body under the floor with no stated reason |
| 11 | Numbers have before → after and conditions | a bare percentage or "빨라졌다" |
| 12 | Redaction clean (B5) | any path, host, secret, internal-only link, or uncleared research data remains |
| 13 | Terms defined (B1) | an abbreviation or ID appears with no explanation |
| 14 | Publish left off, blog-ready verdict stated (B7, B8) | Publish set by Claude, or no verdict given |
