# Project Description

Mobile Visual QA Agent is a native macOS developer tool that helps mobile engineers compare an implemented app screenshot against a Figma frame export. The MVP focuses on spacing and color regressions because they are common in UI review, visually demonstrable, and feasible to analyze locally.

## Short Pitch

Drag in an app screenshot and a Figma reference, run Compare, and get a Markdown QA report with severity-ranked spacing and color findings that can be pasted into a PR or issue.

## Technical Highlights

- SwiftUI single-window workflow with drag-and-drop image input, file picker fallback, previews, metadata, and report copy action.
- Image normalization modes for comparing screenshots with different pixel dimensions.
- CoreGraphics-backed bitmap sampling for deterministic color analysis with sampled hex values.
- Rough visual-bound spacing analysis for major margin, padding, and center-alignment drift.
- Figma-reference marker overlays that connect visual evidence to report findings.
- Markdown report renderer with severity counts, grouped findings, confidence notes, and next actions.
- Provider abstraction with offline mock mode and an OpenAI Responses API implementation for multimodal report rewriting.
- Reproducible synthetic sample comparisons and walkthrough GIF generation through `Scripts/GenerateSampleAssets.swift`.

## Product Priorities

- Improve spacing precision on real production screenshots.
- Add adjustable sensitivity controls for spacing and color thresholds.
- Export annotated visual evidence as PNG.
- Save and reload comparison sessions.
- Support batch QA for release review workflows.
