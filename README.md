# Mobile Visual QA Agent

Mobile Visual QA Agent는 모바일 UI 리뷰를 위한 네이티브 macOS SwiftUI 개발자 도구입니다. 구현된 앱 스크린샷과 Figma frame export를 비교해 spacing/color regression을 감지하고, Figma 기준 이미지 위에 번호 마커를 표시한 뒤, PR이나 이슈에 바로 붙일 수 있는 한국어 Markdown QA 리포트를 생성합니다.

핵심 workflow는 local-first입니다. 두 이미지를 drag-and-drop으로 넣고, 정규화 방식을 선택한 뒤, 비교를 실행하고, Figma 위의 numbered marker와 리포트를 함께 확인합니다. OpenAI provider는 선택 기능입니다. API key가 있으면 deterministic report와 두 이미지를 기반으로 더 자연스러운 multimodal 리포트로 다시 작성할 수 있지만, 앱의 기본 QA workflow는 네트워크 없이도 동작합니다.

![Mobile Visual QA Agent walkthrough](Docs/walkthrough.gif)

## 왜 만들었나

모바일 엔지니어는 UI 구현 후 simulator screenshot과 Figma export를 나란히 놓고 차이를 직접 확인하는 경우가 많습니다. 이 과정은 중요하지만 반복적이고, 사람마다 리뷰 기준이 달라지기 쉽습니다.

- 미묘한 spacing drift는 눈으로 놓치기 쉽습니다.
- color token mismatch는 한 화면에서는 괜찮아 보여도 여러 화면에 반복되면 품질 문제가 됩니다.
- 리뷰 코멘트가 텍스트만 있으면 어느 영역을 수정해야 하는지 다시 찾는 비용이 생깁니다.
- Figma API 연동은 OAuth, 권한, 파일 접근 처리가 필요해서 MVP나 개인 개발자 도구로는 과합니다.

이 프로젝트는 이 수동 리뷰 루프를 작은 AI-ready developer tool로 바꾸는 시도입니다. 중요한 설계 방향은 **먼저 측정하고, 그 다음 설명한다**입니다. deterministic analyzer가 색상과 간격 차이를 먼저 계산하고, provider layer는 그 결과를 더 읽기 좋은 리포트로 다듬는 역할을 합니다.

## 주요 기능

- 앱 스크린샷과 Figma export를 drag-and-drop 또는 file picker로 입력합니다.
- 이미지 크기가 다르면 사용자가 선택한 방식으로 정규화합니다.
- 고정된 상대 영역을 샘플링해 의미 있는 색상 차이를 감지합니다.
- foreground bounds를 추정해 주요 margin, padding, alignment drift를 감지합니다.
- 감지된 finding을 Figma 기준 이미지 위에 번호 마커로 표시합니다.
- severity, confidence, 관찰 내용, 확인할 부분이 포함된 한국어 Markdown QA 리포트를 생성합니다.
- offline `Mock` mode와 optional `OpenAI` provider mode를 지원합니다.

## Sample Workflow

준비된 sample comparison은 [`Samples`](Samples)에 있습니다.

- [`01-onboarding-spacing-and-button`](Samples/01-onboarding-spacing-and-button): hero spacing과 CTA color drift
- [`02-checkout-surface-and-padding`](Samples/02-checkout-surface-and-padding): card surface, padding, button position drift
- [`03-profile-header-alignment`](Samples/03-profile-header-alignment): header alignment, avatar tint, action spacing drift

각 sample directory에는 다음 파일이 포함되어 있습니다.

- `figma-reference.png`
- `app-screenshot.png`
- expected finding을 설명한 `README.md`

앱을 실행한 뒤 `app-screenshot.png`를 App Screenshot 영역에, `figma-reference.png`를 Figma Screenshot 영역에 넣고 `비교`를 실행하면 됩니다.

## 아키텍처

```mermaid
flowchart LR
    AppShot["앱 스크린샷"]
    FigmaShot["Figma export"]

    AppShot --> DropZones["SwiftUI 입력 workspace<br/>ImageDropZone + ScreenshotPreview"]
    FigmaShot --> DropZones
    DropZones --> VM["ComparisonViewModel"]
    VM --> Normalizer["ImageNormalizer<br/>Figma를 앱 크기에 맞춤<br/>또는 앱을 Figma 크기에 맞춤"]
    Normalizer --> Color["ColorAnalyzer<br/>영역 샘플링 + RGB delta"]
    Normalizer --> Spacing["SpacingAnalyzer<br/>foreground bounds + margin/alignment delta"]
    Color --> Findings["VisualFinding[]<br/>category, severity, confidence, location"]
    Spacing --> Findings
    Findings --> Markers["AnnotatedFigmaPreview<br/>Figma 위 번호 마커"]
    Findings --> Renderer["MarkdownReportRenderer<br/>한국어 deterministic report"]
    Renderer --> Provider{"Provider mode"}
    Provider --> Mock["MockVisualQAProvider<br/>offline report"]
    Provider --> OpenAI["OpenAIVisualQAProvider<br/>optional multimodal rewrite"]
    Mock --> Report["FindingsReportView<br/>Markdown copy"]
    OpenAI --> Report
```

### 데이터 흐름

```mermaid
sequenceDiagram
    participant User as 사용자
    participant App as SwiftUI App
    participant VM as ComparisonViewModel
    participant Local as Local Analyzer
    participant Provider as QA Provider

    User->>App: 앱 스크린샷과 Figma export 입력
    User->>App: 정규화 mode 선택
    User->>App: 비교 실행
    App->>VM: compare()
    VM->>Local: 정규화, 색상 샘플링, spacing 추정
    Local-->>VM: 구조화된 VisualFinding 반환
    VM->>App: Figma marker 렌더링
    VM->>Provider: deterministic report + 정규화된 이미지 전달
    alt Mock mode
        Provider-->>VM: offline 한국어 Markdown report
    else OpenAI mode
        Provider-->>VM: multimodal rewritten 한국어 Markdown report
    end
    VM-->>App: 리포트 표시
    User->>App: Markdown을 PR 또는 issue에 복사
```

### 설계 결정

- **Local-first by default:** deterministic path는 API key, 네트워크, Figma 인증 없이 동작합니다.
- **Figma API 대신 screenshot input:** OAuth와 file permission 없이 누구나 바로 시도할 수 있는 workflow를 우선했습니다.
- **AI보다 deterministic analysis 먼저:** color/spacing finding은 로컬 이미지 처리로 계산하고, provider output은 설명과 리포트 품질을 높이는 레이어로 둡니다.
- **Provider boundary:** `VisualQAProvider`를 통해 model integration을 image loading, local analysis, SwiftUI state와 분리했습니다.
- **한국어 output:** 실제 한국어 모바일 엔지니어링 리뷰에 바로 쓸 수 있도록 리포트는 한국어가 기본입니다. 단, hex color, padding, margin, Figma, PR처럼 영어가 더 명확한 기술 용어는 유지합니다.
- **Normalized marker location:** finding은 Figma-relative marker position을 갖기 때문에 preview 크기가 바뀌어도 overlay 위치가 유지됩니다.

## 실행 방법

요구사항:

- Xcode가 설치된 macOS
- Swift/Xcode command line tools
- 선택 사항: OpenAI provider mode 사용을 위한 OpenAI API key

빌드:

```sh
xcodebuild -project MobileVisualQA.xcodeproj -scheme MobileVisualQA -destination 'platform=macOS' build
```

테스트:

```sh
xcodebuild -project MobileVisualQA.xcodeproj -scheme MobileVisualQA -destination 'platform=macOS' test
```

sample image와 walkthrough GIF 재생성:

```sh
swift Scripts/GenerateSampleAssets.swift
```

Xcode에서 열기:

```sh
open MobileVisualQA.xcodeproj
```

## Provider Modes

- `Mock`: 기본 mode입니다. 네트워크를 사용하지 않으며 deterministic local validation과 test에 적합합니다.
- `OpenAI`: 앱 스크린샷, Figma 스크린샷, deterministic report를 OpenAI Responses API로 보내 더 자연스러운 한국어 리포트로 다시 작성합니다. 앱에서 API key를 입력해야 합니다.

OpenAI provider는 의도적으로 optional입니다. 핵심 비교 workflow는 네트워크 없이도 유용해야 하기 때문입니다.

## 한계

- MVP는 앱 스크린샷 1장과 Figma export 1장을 비교합니다.
- 이미지 크기가 다르면 선택된 mode에 따라 한쪽 이미지를 다른 쪽 크기에 맞춰 정규화합니다.
- Color analysis는 고정된 상대 영역을 샘플링하므로 작은 icon, 얇은 border, gradient, text anti-aliasing 차이를 놓칠 수 있습니다.
- Spacing analysis는 background 대비 major foreground bounds를 추정하므로 component 내부 gap이나 text baseline 차이를 놓칠 수 있습니다.
- 현재 typography, copy, accessibility contrast, motion, semantic component 차이는 감지하지 않습니다.
- Figma API import, GitHub PR comment, batch mode, annotated image export는 future work입니다.

## Product Direction

Mobile Visual QA Agent is designed as a practical developer tool, not a prompt-only wrapper. The core value starts with local deterministic analysis, while the provider layer remains optional and improves the readability of the generated QA report.

Near-term product priorities:

- improve spacing precision on real app screens with denser edge and component-region detection
- add sensitivity controls for spacing and color thresholds
- support exporting annotated Figma evidence as an image
- save and reload comparison sessions
- add batch comparison for common release QA workflows
