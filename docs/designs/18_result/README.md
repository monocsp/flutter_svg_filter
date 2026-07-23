# 18_result

> 🤖 Figma에서 자동 추출 — `extract_doc.dart`
> [Figma 원본 열기](https://www.figma.com/file/6AjPJmkoDHz7TWQ0tvcHgL/?node-id=3374-58588)
> 추출 시각: 2026-07-23T23:30:04.214921

## 📋 Frame 목록 (2개)

| # | Frame | Size | Scale | 파일 |
|---|---|---|---|---|
| 1 | background | 563×1218 | 2.0 | [PNG](./background.png) · [MD](./background.md) · [Tree](./background.tree.json) · [Texts](./background.texts.json) · [Typo](./background.typography.md) |
| 2 | Content | 375×817 | 2.0 | [PNG](./content.png) · [MD](./content.md) · [Tree](./content.tree.json) · [Texts](./content.texts.json) · [Typo](./content.typography.md) |

## 📁 파일 구조

각 frame당 3개 파일:
- `*.png` — 시각 확인용
- `*.tree.json` — 노드 트리 + 텍스트 + 좌표 (LLM 변환 시 정확도 보장)
- `*.md` — 자동 생성 골격 (의미적 정제 필요)

## 🔄 재실행

```bash
cd tools/figma_extractor
dart run bin/extract_doc.dart --node "3374:58588"
```

