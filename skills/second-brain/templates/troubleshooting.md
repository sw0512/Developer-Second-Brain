---
title: "{{제목}}"
date: {{YYYY-MM-DD}}
project: {{repo-name}}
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
    type: troubleshooting
    alternates: []
  explanation: "{{evidence 신호에서 렌더된 한 줄}}"
# 다른 목적(resume/interview/portfolio) Assessment는 이후 버전에서 필요 시 계산
---

# {{제목}}

> {{처음 보는 독자를 위한 1~2문장: 어떤 서비스/시스템에서, 무엇에 관한 글인가}}

## 🐞 문제
무슨 일이 있었는가? 증상, 에러 메시지, 재현 조건을 구체적으로.

```
(실제 에러 로그 / 스택트레이스)
```

## 🔍 원인
왜 발생했는가? 근본 원인(root cause)을.

## 🛠 시도한 것들
- 시도 1 → 결과
- 시도 2 → 결과

## ✅ 최종 해결
어떻게 해결했는가? 핵심 변경 사항과 코드.

<!-- 스니펫은 이 문서만 보고 재현 가능해야 한다.
     등장하는 상수·설정값은 반드시 실제 값을 함께 적는다 (이름만 두지 말 것).
     값이 여럿이면 상수 블록을 로직 위에 따로 둔다. -->

```
(상수 — 이름 = 실제 값 + 단위/의미 주석)
```

```
(핵심 로직 코드)
```

### 이 숫자들은 어떻게 정했나
튜닝 상수마다: **의미(단위/정의)** · **정한 방법**(측정 / 계산 / 눈으로 맞춤 — 감이면 감이라고
쓴다) · **바꾸면 뭐가 깨지는지**(동작하는 범위, 벗어나면 나타나는 증상).
서로 물려 있는 값이 있으면 (A를 바꾸면 B도 다시 계산해야 함) 그 의존 관계를 명시한다.
모르는 값은 지어내지 말고 `(미확인)`.

## 💡 배운 점
다음에 같은 상황을 만나면 무엇을 기억해야 하는가? 재사용 가능한 교훈.

## 🎤 면접 활용 포인트
이 경험이 답이 될 수 있는 예상 질문. (있으면)
