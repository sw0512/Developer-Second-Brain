---
title: "{{제목}}"
date: {{YYYY-MM-DD}}
project: {{repo-name}}
status: accepted   # proposed | accepted | superseded
tags: [{{기술, 키워드}}]

# Evidence — observed, purpose-independent facts (references/detection-rules.md)
evidence:
  contributing_signals:
    - group: {{difficulty|decision|novelty|domain}}
      support: "{{관찰된 사실 한 줄}}"
  resolution: {{confirmed|partial|none}}
  explicit_request: {{true|false}}
  negatives: []

# Assessment — judgments derived from Evidence for this purpose
assessment:
  purpose: documentation
  should_document: true
  importance: "{{⭐ 개수}}"
  confidence: {{high|medium|low}}
  classification:
    type: adr
    alternates: []
  explanation: "{{evidence 신호에서 렌더된 한 줄}}"
# 다른 목적(resume/interview/portfolio) Assessment는 이후 버전에서 필요 시 계산
---

# ADR: {{제목}}

> {{처음 보는 독자를 위한 1~2문장: 어떤 서비스/시스템에서, 무엇에 관한 글인가}}

## 📌 배경 / 문제
어떤 결정을 내려야 했는가? 어떤 제약과 요구사항이 있었는가?

## 🔀 후보들
| 후보 | 장점 | 단점 |
|------|------|------|
| A | | |
| B | | |
| C | | |

## ✅ 최종 선택
무엇을 선택했는가.

## ⚖️ Trade-off
**얻은 것** / **포기한 것** / **남은 구멍** 으로 나눠 쓴다. 포기한 것이 없는 결정은 아직 덜 쓴 것이다.

## 📈 결과 / 영향
(가능하면 측정치: 지연시간, 처리량, 에러율, 비용 등)
<!-- 수치는 실제 측정값만. 추정이면 "추정"이라고, 안 재봤으면 `(미확인)`이라고 쓴다. -->

## ⚙️ 확정한 설정값
이 결정으로 함께 정해진 임계값·타임아웃·크기 등이 있으면: **값 · 정한 근거 · 서로 물린 관계**.
(예: 타임아웃 ↔ 재시도 횟수, 배치 크기 ↔ 메모리 상한) 없으면 이 절은 지운다.

## 🎤 면접 활용 포인트
"왜 {{선택한 기술}}을 선택했나요?"에 대한 답의 핵심.
