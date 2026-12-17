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
    type: til
    alternates: []
  explanation: "{{evidence 신호에서 렌더된 한 줄}}"
# 다른 목적(resume/interview/portfolio) Assessment는 이후 버전에서 필요 시 계산
---

# TIL: {{제목}}

> {{처음 보는 독자를 위한 1~2문장: 어떤 서비스/시스템에서, 무엇에 관한 글인가}}

## 📚 오늘 배운 것
핵심 내용을 간단히.

<!-- 등장하는 상수·설정값은 실제 값까지. 이름만 남기면 나중에 재현이 안 된다. -->
```
(예시 코드 / 명령어)
```

## 🔧 프로젝트 적용
지금 하는 일에 어떻게 쓰이는가? (있으면)

## ➕ 더 파볼 것
연결해서 학습하면 좋은 주제.
