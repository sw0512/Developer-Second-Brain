# Blog review — deciding whether a post may go public

`blog-standard.md` says how to *write* a publishable document. This file says how to *review* one
and who decides. Run it:

- when the user asks to review, check, or publish a post (`/review-post`, "검토해줘", "올려도 돼?"),
- **before `Publish` is turned on for any page, by anyone's request** — including a batch, and
  including pages this skill did not write.

It exists because of 2026-12-23: a batch of short summaries went public, one of them three paragraphs
with its internal metadata showing. The user had been asked "publish these?", but nobody had told them
the posts were under the standard. An approval given without a verdict in sight is not a review.

## Verdict — one of three

| Verdict | Condition | What happens |
|---|---|---|
| ✅ 공개 가능 | no blocker, at most two 보강 rows | ask whether to turn `Publish` on |
| 🟡 보강 후 공개 | no blocker, three or more 보강 rows | list the fixes; keep `Publish` off |
| ⛔ 공개 불가 | any blocker | name the blocker; keep `Publish` off |

Do not soften a verdict because the post is already public or the user is in a hurry. The user may
overrule it; say what the reader will see if they do.

## Blockers — one is enough

| # | Check | Fails when |
|---|---|---|
| X1 | Length | body under 3,000자 (troubleshooting), 2,500자 (adr), 800자 (til) |
| X2 | Finished | troubleshooting `Status` is not `Resolved`, adr is still `Proposed`, or the stated root cause is a guess presented as fact |
| X3 | Nothing private | secret, email, private host, another person's name, or uncleared research data in the body |
| X4 | Internal notes | `evidence` / `assessment` fields visible outside the `🧾 메타데이터` toggle |
| X5 | Facts hold | a number, quote, or code block that the source (repo, PR, log) contradicts, or that cannot be traced and is not marked `(미확인)` |
| X6 | Stranger test | after reading only the post, you cannot say what the product is, what went wrong or was decided, and why the answer works |

**X1 is measured, not estimated.** Count the body with code and tables included, runs of whitespace
as one character, and the `태그:` line, `🧾 메타데이터`, and `근거` section left out. Use a script; do
not guess from how long it looks. An honest `(미확인)` cause does not fail X2 when the post is openly
about what is not known.

## 보강 rows — fix before publishing when there are three or more

| # | Check | Fails when |
|---|---|---|
| F1 | Context first | no blockquote at the top saying what the product is and what the post is about |
| F2 | Real evidence | troubleshooting with no error, log, or code; adr with no observed fact behind the decision |
| F3 | Attempts | troubleshooting with fewer than two attempts written as tried → happened → why not enough |
| F4 | Cost of the choice | adr with fewer than three candidates, or no 포기한 것 |
| F5 | Numbers | a result with no before → after or conditions; a tuned value with no origin |
| F6 | Terms | an abbreviation, project name, or internal ID used before it is explained |
| F7 | Voice | reads as a report or changelog ("PR #64는 …한다") instead of what I saw, tried, and learned |
| F8 | Lessons transfer | 배운 점 only restates the fix |
| F9 | Links | `[[wikilink]]`, vault file name, local path, or a bare `#96` a reader cannot open |
| F10 | Title | the reader cannot tell the cause or answer from the title |

## How to review

1. Fetch the page. Judge the page as it is now, not what you remember writing.
2. Measure X1. Check X2 against the page's `Status`.
3. Check X5 against the source when it is reachable: open the PR or file and compare the numbers and
   code. When it is not, say which claims you could not check. Never count an unchecked claim as passed.
4. Read once as a stranger for X6 and F1–F10. For every failure, quote the sentence or name the
   section, and say what to add. "더 자세히" is not a finding.
5. Report in the format below, **then stop and wait**. The report and turning `Publish` on never
   happen in the same turn.

```
📋 공개 검토: <제목>
<Notion 링크>

판정: ⛔ 공개 불가 (트러블슈팅, 452자)

막는 것
- 분량: 452자 / 최소 3,000자
- 맥락: FinSight와 Replay 화면이 무엇인지 설명이 없음

보강할 것
- 증거: 실제 에러 메시지와 재시도 코드가 없음 → FE PR #64에서 가져오기

확인 못 한 것
- "청크를 제거해 재현했다": 기록을 찾지 못함
```

For several posts, give one table (제목 · 링크 · 글자 수 · 판정 · 가장 큰 이유), blockers first. Every page
keeps its own Notion link: the approval has to be about posts the user can open.

## After the verdict

- `Publish` goes on only for pages whose verdict the user has seen and approved. "전부 올려줘" covers
  the pages in the table, and none that were left out of it.
- When fixing a post, take the missing part from the repo, PR, or conversation. Do not pad to reach
  X1, and do not invent (writing-rules R5). If the material is not there, say so: the honest answer
  may be a shorter type (`til`) or staying private.
- After any fix, review again from step 1.

## What is enforced, and where

| Layer | Covers | Does not cover |
|---|---|---|
| This file | every row above | a session that does not load the skill |
| `hooks/guard-vault-write.sh` | Claude Code turning `Publish` on before the review was shown and answered | Codex, claude.ai chat, ticking the box in Notion |
| Site sync (`scripts/post-rules.mjs` in the site repo) | every path: X1, X4, `Status`, secrets and emails. A failing post is not published even with `Publish` on | anything that needs reading: X5, X6, F-rows are warnings at most |

The length floors live here, in `blog-standard.md` B3, and in the site's `post-rules.mjs`. Change all
three together.
