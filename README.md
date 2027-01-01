# 冴え (Sae)

**[한국어](#ko)** · **[日本語](#ja)** · **[English](#en)**

[![Tests](https://github.com/2daKaizen-gun/sae/actions/workflows/tests.yml/badge.svg)](https://github.com/2daKaizen-gun/sae/actions/workflows/tests.yml)

<a id="ko"></a>

## 소개

약 80초 반응시간 테스트로 그날의 각성도를 재서 0–100의 하루 점수로 기록하는 iOS 앱입니다. 웨어러블 기기는 쓰지 않습니다.
v2에서는 유효한 측정 하나가 밤하늘의 별 하나가 됩니다.
이름은 일본어 「頭が冴える」(머리가 맑다)에서 따왔고, 한국어·일본어·영어를 지원합니다.

일본에서는 「睡眠負債」(수면 빚)라는 말을 흔히 쓰지만, 내가 얼마나 졸린지는 스스로 판단하기 어렵습니다.
정신운동 각성 과제(PVT)는 수면 연구에서 쓰는 표준 테스트로, 잠이 부족하면 반응시간이 측정할 수 있을 만큼 느려집니다.
반응시간 앱은 대부분 게임이고 수면 앱은 대부분 자는 동안 기록하는 앱이라, 낮에 지금 얼마나 깨어 있는지 확인하는 앱을 만들고 싶었습니다.

## 측정하는 것

| 신호 | 방법 | iOS | 점수에 포함? |
|------|------|-----|-------------|
| 각성도 | PVT 반응시간 테스트(12회) | `CADisplayLink`, `UITouch.timestamp` | 예 |
| 심박 변이도(HRV) | HealthKit의 SDNN | HealthKit | 아니요, 참고용 |
| 손떨림 | 10초 동안 들고 있을 때의 5–12 Hz 대역 | CoreMotion | 아니요, 참고용 |

## 스크린샷

| 온보딩 | 홈 | 별 카드 | 테스트 | 결과 | 추이 |
|---|---|---|---|---|---|
| <img src="docs/screenshots/ko-1-onboarding.png" width="130" alt="Onboarding (KO)"> | <img src="docs/screenshots/ko-2-home.png" width="130" alt="Home (KO)"> | <img src="docs/screenshots/ko-3-star.png" width="130" alt="Star card (KO)"> | <img src="docs/screenshots/ko-4-test.png" width="130" alt="Test (KO)"> | <img src="docs/screenshots/ko-5-result.png" width="130" alt="Result (KO)"> | <img src="docs/screenshots/ko-6-trend.png" width="130" alt="Trend (KO)"> |
| <img src="docs/screenshots/ja-1-onboarding.png" width="130" alt="Onboarding (JA)"> | <img src="docs/screenshots/ja-2-home.png" width="130" alt="Home (JA)"> | <img src="docs/screenshots/ja-3-star.png" width="130" alt="Star card (JA)"> | <img src="docs/screenshots/ja-4-test.png" width="130" alt="Test (JA)"> | <img src="docs/screenshots/ja-5-result.png" width="130" alt="Result (JA)"> | <img src="docs/screenshots/ja-6-trend.png" width="130" alt="Trend (JA)"> |
| <img src="docs/screenshots/en-1-onboarding.png" width="130" alt="Onboarding (EN)"> | <img src="docs/screenshots/en-2-home.png" width="130" alt="Home (EN)"> | <img src="docs/screenshots/en-3-star.png" width="130" alt="Star card (EN)"> | <img src="docs/screenshots/en-4-test.png" width="130" alt="Test (EN)"> | <img src="docs/screenshots/en-5-result.png" width="130" alt="Result (EN)"> | <img src="docs/screenshots/en-6-trend.png" width="130" alt="Trend (EN)"> |

| 고르기 (한) | 완성 (한) | 고르기 (日) | 완성 (日) | 고르기 (EN) | 완성 (EN) |
|---|---|---|---|---|---|
| <img src="docs/screenshots/ko-7-choose.png" width="130" alt="Choosing an experiment (KO)"> | <img src="docs/screenshots/ko-8-finished.png" width="130" alt="Finished constellation (KO)"> | <img src="docs/screenshots/ja-7-choose.png" width="130" alt="Choosing an experiment (JA)"> | <img src="docs/screenshots/ja-8-finished.png" width="130" alt="Finished constellation (JA)"> | <img src="docs/screenshots/en-7-choose.png" width="130" alt="Choosing an experiment (EN)"> | <img src="docs/screenshots/en-8-finished.png" width="130" alt="Finished constellation (EN)"> |

<sub>iOS 26.4 시뮬레이터(iPhone 17 Pro), 기본 다크 모드, 데모 데이터와 <code>-hideLab</code>을 쓴 DEBUG 빌드. 위 표는 위에서부터 한국어·일본어·영어이고, 아래 표는 v2의 실험 화면입니다. 점수는 합성 시행을 실제 채점기로 계산한 값입니다. 테스트 화면은 자극이 켜진 순간입니다.</sub>

## 동작 방식

- **반응시간 측정**: 자극 시각은 `CADisplayLink`의 프레임 타임스탬프에서, 탭 시각은 `UITouch.timestamp`에서 가져옵니다. 그래서 그리기와 이벤트 처리의 지연이 반응시간에 더해지지 않습니다. 두 값이 같은 시계를 쓰는지 실행 중에 확인합니다. → [`timing-engine.md`](docs/timing-engine.md)
- **점수(0–100)**: PVT 결과로만 계산하고, 점수의 모든 부분을 원래 숫자까지 거슬러 올라가 확인할 수 있습니다. 유효하지 않은 세션은 낮은 점수가 아니라 점수 없음이 됩니다. → [`score-algorithm.md`](docs/score-algorithm.md)
- **데이터**: 모두 기기 안(SwiftData)에만 저장합니다. 원래 시행도 저장해서 지난 점수를 다시 계산할 수 있고, 전부 지우는 화면이 있습니다.
- **추이**: Swift Charts로 최근 14일을 보여 줍니다. 유효한 점수가 없는 날은 0으로 그리지 않고 비워 둡니다. VoiceOver 사용자는 오디오 그래프로 들을 수 있습니다.
- **밤하늘**(v2): 별의 빛줄기 12개는 그날의 반응 12번이고, 길이는 그날 중앙값에 견준 값입니다. 별은 평가가 아니라서 크기·밝기·색이 모두 같고, 빠른 날과 느린 날이 구별되지 않습니다. 처음 5개는 연습 별, 다음 7개는 작은곰자리를 채웁니다. 별을 누르면 그날의 점수와 근거가 나옵니다. 별은 저장하지 않고 원래 시행에서 다시 그립니다.
- **실험**(v2): 작은곰자리를 다 채우면 바꿀 것 하나(예: 30분 일찍 눕기)와 별자리를 골라 시작합니다. 그 뒤의 측정만 그 별자리의 별이 되고, 다 차면 평소의 측정과 비교한 결론이 나옵니다. 차이가 평소 흔들림(표준편차)보다 클 때만 "달랐다"고 말하고, 이 규칙이 임시라는 것과 원인을 증명하지 않는다는 것을 화면에 적습니다. 결론이 무엇이든 화면의 구성과 색, 사에짱의 말은 같습니다. → [`score-algorithm.md`](docs/score-algorithm.md) §8
- **캐릭터**: 사에짱이 결과에 한마디 하지만, 사람이 아니라 측정만 묘사합니다("이번 측정에선 반응이 조금 느린 편이었어요"). 이 부분은 점수를 읽기만 하는 별도 타깃입니다.
- **언어**: String Catalog로 한국어·일본어·영어를 지원합니다. 어느 언어든 문자열이 빠지면 테스트가 실패합니다.
- **디자인**: 다크 모드가 기본이고, 라이트는 앱 설정에서 고를 때만 씁니다. 밤하늘은 어느 모드에서든 어둡고, 강조색은 별과 자극에 쓰는 시안 하나입니다. 테스트 화면도 모드와 상관없이 같은 남색이라 자극 대비(9.9:1)가 설정에 따라 달라지지 않습니다. 점수에 색 구간을 두지 않고, 점수의 근거가 된 숫자를 항상 보여 줍니다.
- **접근성**: 모든 화면이 CI에서 애플의 접근성 점검을 라이트·다크 모드와 가장 큰 글자 크기에서 통과합니다.

프로젝트 규칙(측정 정확도 우선 등)은 [`CONSTITUTION.md`](docs/CONSTITUTION.md)에 있습니다.

## 상태

**v1.0은 완성했고([릴리스](https://github.com/2daKaizen-gun/sae/releases/tag/v1.0)), 지금은 v2 "나만의 밤하늘"을 만들고 있습니다.** 유효한 측정 하나가 별 하나가 되고, 사용자가 고른 실험 하나가 별자리 하나가 됩니다. 그 아래에서 앱은 한 사람 안에서 조건을 바꿔 비교하는 실험 노트로 동작합니다. 계획과 진행 상황은 [`ROADMAP.md`](docs/ROADMAP.md)에 있습니다.

지금 앱에서 되는 것: PVT 점수·심박 변이도·손떨림(v1.0), 그리고 v2의 별·홈 밤하늘·별 카드, 실험 고르기·별자리 완성과 결론. 전체 흐름을 CI의 iOS 시뮬레이터에서 테스트합니다.

아직 안 되는 것: 직접 만드는 별자리, 수면 시간과 함께 보기, 알림, 위젯.

하지 않은 것:

- **실제 iPhone에서 검증하지 않았습니다.** iPhone이 없어서 위의 내용은 모두 시뮬레이터에서만 확인했습니다. 시뮬레이터에는 터치 센서, 디스플레이 패널, 모션 센서가 없어서 실기기의 타이밍, 120 Hz ProMotion, 하드웨어 손떨림은 테스트하지 못했습니다. 시뮬레이터로 확인할 수 있는 것(시계 계약, 타이밍 랩, 실제로 탭하는 세션 전체)은 [#5](https://github.com/2daKaizen-gun/sae/issues/5)에 기록했고, 이 이슈는 열어 둡니다.
- 화면·터치 지연을 보정하지 않았습니다(보정값 0). 재려면 포토다이오드가 필요합니다. ([`timing-engine.md`](docs/timing-engine.md) §8-3)
- 심박 변이도와 손떨림은 믿을 만한 기준값을 아직 찾지 못해 점수에 넣지 않았습니다.
- App Store에 올리지 않았습니다.

### 배운 점

- **반응시간은 두 타임스탬프만큼만 정확합니다.** 자극 시각을 화면 프레임에서, 탭 시각을 터치 이벤트에서 가져오고, 둘이 같은 시계인지 실행 중에 확인한 것이 점수 계산의 어떤 세부보다 중요했습니다.
- **점수 없음이 낮은 점수보다 정직합니다.** false start가 많거나 응답이 너무 적은 세션은 각성도에 대해 아무것도 말해 주지 않으므로, 나쁜 점수 대신 점수를 내지 않습니다.
- **디자인 결정이 측정 결정이 될 수 있습니다.** 예전 초록 자극은 대기 패드와 대비가 1.74:1이었습니다. 9.9:1로 올리면 테스트 조건도 바뀌므로, 테스트 화면을 모든 모드에서 같은 남색으로 고정하고 그 변경을 타이밍 문서에 적었습니다.
- **자동 접근성 점검은 실제 버그를 찾습니다.** 대비가 부족한 남색 제목 바, 홈 인디케이터에 반쯤 가려진 시작 버튼, 한쪽 모드에서만 생기는 문제를 잡았습니다. 그래서 점검을 라이트와 다크 양쪽에서 돌립니다.
- **검증하지 않은 것을 적습니다.** 시뮬레이터는 로직을 증명할 뿐 하드웨어는 증명하지 못하고, 이 README에 그렇게 적었습니다.

## 빌드와 실행

**필요한 것:** Xcode 26(26.4로 개발)과 iOS 17 이상의 iPhone 시뮬레이터 또는 iPhone. 앱은 iPhone 전용, 세로 전용입니다. 패키지는 모두 로컬이라 패키지 관리자 설정이 필요 없습니다.

```sh
git clone https://github.com/2daKaizen-gun/sae.git
cd sae
open Sae.xcodeproj          # iPhone 시뮬레이터에서 "Sae" 스킴을 실행
```

**테스트** — 세 묶음이 있고, 모두 [CI](.github/workflows/tests.yml)가 풀 리퀘스트마다 돌립니다.

```sh
cd SaeTiming && swift test  # 측정 코어 + 캐릭터·밤하늘 계층, 155개, 시뮬레이터 필요 없음

xcodebuild test -project Sae.xcodeproj -scheme Sae \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'   # 앱 계층(42) + UI 테스트(44)
```

| 묶음 | 실행 | 증명하는 것 |
|------|------|------------|
| `SaeTiming/Tests` (`SaeTimingTests`, `SaeVoiceTests`, `SaeSkyTests`) | `swift test` · **PR과 `main` 푸시마다 CI** | 반응시간 계산과 분류, ISI 일정, 자극 일정, 시계 계약, 세션 유효성, 점수의 모든 기준점과 문서에 실은 계산 예시, 추이 데이터, 심박 변이도 선택, 합성 신호로 한 손떨림 분석, 사에짱의 대사 선택, v2 실험 판정(연습 별·기준·세 가지 결론과 문서의 계산 예시), v2 별 모양(속도가 드러나지 않음, 무응답은 빈 자리)과 별자리 카탈로그의 모든 항목, 측정이 놓이는 자리(점수와 무관함), 모든 별자리에서 누른 별이 열리는지(붙어 있는 별 포함) |
| `SaeTests` | `xcodebuild test`(iOS 시뮬레이터) · **PR과 `main` 푸시마다 CI**(러너의 최신 Xcode 26) | 기기 저장소에 들어가는 것: 유효한 세션은 원래 시행과 그날 점수를 저장하고 무효 세션은 점수를 저장하지 않음, 하루 점수 하나(그날 마지막 유효 세션, 나중의 무효 세션은 아무것도 지우지 않음), 저장된 측정에서 다시 그린 별과 점수가 처음과 같음, 첫 측정의 판정, 전체 삭제 뒤 아무것도 남지 않음, 추이의 오디오 그래프 데이터, 자극 패드 높이 규칙, 모든 문자열이 세 언어로 같은 서식 지정자와 함께 있음, 모든 별자리와 실험 후보의 이름이 세 언어로 있음, 어떤 측정이 어느 실험에 속하는지(시작 뒤의 측정만, 지운 별자리의 측정은 평소 기준에 들어가지 않음), 결론 화면의 숫자가 문서의 계산 예시와 같음, 날짜가 화면의 언어를 따름 |
| `SaeUITests` | 같은 명령(XCUITest) · **CI** | **유효한 세션 전체** — 안내 → 실제 테스트(UI 테스트가 자극이 보일 때 탭) → 점수가 나온 결과 → 홈의 첫 별. 실험을 고르고 그만두는 흐름, 마지막 별을 실제로 재서 별자리를 완성하는 흐름, 결론이 달라도 화면 구성이 같음, 별을 누르면 나오는 그날 결과, 다크 기본과 라이트 선택, 첫 실행 흐름, 지원하지 않는 언어의 휴대폰에서 문구와 날짜가 한국어로 나옴, 데이터 삭제(취소하면 그대로, 확인하면 삭제), 테스트 화면을 포함한 모든 사용자 화면의 애플 접근성 점검(라이트·다크, 가장 큰 글자 크기). 예외는 하나로, 코드에 이유를 적었습니다: 시스템이 크기를 정하는 '완료' 바 버튼. |

`xcode-select`가 Xcode가 아니라 Command Line Tools를 가리키면 명령 앞에 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`를 붙이세요.

### 프로젝트 구조

| 경로 | 내용 |
|------|------|
| `SaeTiming/Sources/SaeTiming` | **측정 코어** — 반응시간 계산, 시행 분류, ISI 일정, 자극 일정, 시계 계약, 세션 요약과 유효성, 사에 점수, 추이 데이터, 심박 변이도 표본 선택, 손떨림 분석. UIKit/SwiftUI를 쓰지 않습니다. |
| `SaeTiming/Sources/SaeVoice` | **캐릭터 계층** — 사에짱의 대사를 고릅니다. `SaeTiming`을 읽기만 하고, `SaeTiming`은 이 계층을 모릅니다. |
| `SaeTiming/Sources/SaeSky` | **밤하늘 계층**(v2) — 반응 12개로 별 모양을 만들고, 별자리 카탈로그를 읽고 검사하며, 측정마다 놓일 자리를 정합니다. 점수는 받지 않습니다. |
| `Sae/` | iOS 앱: 실행 중 타이밍(`PVTSessionRunner`, `TouchCatcher`, `StimulusPad`), SwiftData 모델, HealthKit 읽기, 화면, 밤하늘 그리기(`Sky/`), `DesignSystem/`, String Catalog, 개인정보 매니페스트. |
| `docs/` | 설계 문서(한국어): 콘셉트, 타이밍 엔진, 점수 알고리즘, 캐릭터 말투, 데이터 모델. |
| `tools/` | `make-app-icon.swift` — 앱 아이콘을 다시 만듭니다. |

### DEBUG 실행 인자

*Edit Scheme → Run → Arguments*에서 설정합니다. DEBUG 빌드에만 있고, 데모용 인자는 메모리 저장소를 써서 기기의 데이터를 건드리지 않습니다.

| 인자 | 여는 화면 |
|------|----------|
| `-autolab` | 타이밍 랩(주사율, 시계 계약 차이, 원래 시행을 보는 계기판) |
| `-autointro` / `-autotest` | 테스트 안내 / 테스트 화면 |
| `-homeDemo` | 데모 기록이 있는 홈(별 10개) — `-demoStars N`으로 별 수, `-demoNoHistory`로 빈 하늘 |
| `-starDemo` | 홈에서 마지막 별의 카드를 연 상태 |
| `-demoExperiment N` | `-homeDemo`와 함께: 기준을 채운 뒤 실험을 시작해 별 N개 — `-demoShape 키`로 별자리 |
| `-chooseDemo` | 다음 별자리 고르기 |
| `-constellationDemo` | 완성한 별자리의 결론(문서의 계산 예시와 같은 숫자) — `-demoVerdict within`·`slower`·`stopped` |
| `-resultDemo` | 합성 세션의 결과 화면 — `-demoLapses N`(0–12), `-demoInvalid`, `-demoNoHistory`(첫 측정 대사)를 함께 쓸 수 있음 |
| `-trendDemo` | 데모 10일의 추이 — `-trendSelect N`으로 N일 전을 미리 선택 |
| `-resetOnboarding` | 첫 실행 온보딩을 다시 보여 줌 |
| `-appearance dark` / `light` | 그 실행에서만 화면 모드를 고정. `-resetAppearance`는 저장된 선택을 기본으로 되돌림 |
| `-hideLab` | 홈의 타이밍 랩 링크를 숨김(스크린샷용) |

## 문서

| 문서 | 내용 |
|------|------|
| [`ROADMAP.md`](docs/ROADMAP.md) | 기획 배경, 만든 것, v2 구상, 미룬 일·열린 결정 |
| [`mockups/v2-night-sky.html`](docs/mockups/v2-night-sky.html) | v2 "나만의 밤하늘" 화면 목업(브라우저로 열기) |
| [`CONSTITUTION.md`](docs/CONSTITUTION.md) | 프로젝트 규칙 |
| [`data-model.md`](docs/data-model.md) | SwiftData 스키마(ERD) |
| [`tech-stack.md`](docs/tech-stack.md) | 라이브러리와 고른 이유 |
| [`timing-engine.md`](docs/timing-engine.md) | 타이밍과 보정 |
| [`score-algorithm.md`](docs/score-algorithm.md) | 점수 계산 방법 |
| [`character-voice.md`](docs/character-voice.md) | 사에짱과 세 언어 문구 |

---

<a id="ja"></a>

## 日本語

約80秒の反応時間テストで、その日の頭の冴えを 0–100 で記録する iOS アプリです。ウェアラブル端末は使いません。
名前は「頭が冴える」から取りました。日本語・英語・韓国語に対応しています。
「睡眠負債」という言葉はよく聞きますが、自分の眠気は自分では判断しにくいものです。睡眠研究で使われる PVT（精神運動覚醒課題）では、睡眠が足りないと反応時間がはっきり遅くなります。

v2 では、有効な測定ひとつが夜空の星ひとつになります。

**しくみ**：刺激の時刻は `CADisplayLink` のフレーム時刻、タップの時刻は `UITouch.timestamp` から取り、描画やイベント処理の遅れが反応時間に入らないようにしています。二つが同じ時計かどうかは実行中に確かめます。
スコアは PVT の結果だけから計算し、すべて元の数字までたどれます。有効でない測定には低いスコアではなく「スコアなし」を出します。
星の12本の光は、その日の12回の反応です。長さはその日の中央値との比なので、星から速さや良し悪しは読み取れません。星をタップすると、その日のスコアと根拠が見られます。
こぐま座を描き終えると、変えることをひとつ（例：30分早く布団に入る）と星座を選んで実験を始められます。そのあとの測定で星座がうまると、ふだんの測定と比べた結論が出ます。差がふだんの揺れ（標準偏差）より大きいときだけ「違いがあった」とし、これが仮のルールで、原因の証明ではないことも画面に書いています。
心拍変動（HealthKit）と手のふるえ（CoreMotion）は参考として表示するだけで、スコアには入れていません。データは端末の中だけに保存します。

**技術**：SwiftUI · SwiftData · Swift Charts · HealthKit · CoreMotion · String Catalog
テスト：コア 155 / アプリ 42 / UI 44（アクセシビリティ監査をライト・ダーク・最大文字サイズで実行）。プルリクエストごとに CI で実行します。

**状態**：v1.0 は完成しています。いまは v2「自分だけの夜空」を開発中です（有効な測定ひとつが星ひとつ、自分で選んだ実験ひとつが星座ひとつになります）。計画は [`docs/ROADMAP.md`](docs/ROADMAP.md)（韓国語）にあります。
星とホームの夜空、実験を選ぶ画面、星座の完成と結論はすでに動きます。自分で星座を作る機能、睡眠時間、通知、ウィジェットはまだありません。
実機の iPhone を持っていないため、実機での検証はしていません（シミュレータのみ）。表示・タッチの遅延補正もしていません。
設計ドキュメントは韓国語です：[`docs/`](docs/)

---

<a id="en"></a>

## English

An iOS app that measures how alert you are with a reaction-time test of about 80 seconds, and records it as a daily score from 0 to 100. No wearable needed.
"Sleep debt" (睡眠負債) is a common phrase in Japan, but it's hard to judge your own sleepiness. The Psychomotor Vigilance Task (PVT) is a standard test in sleep research: reaction times get slower in a measurable way when you haven't slept enough.

In v2, every valid measurement becomes a star in your night sky.

**How it works**: the stimulus time comes from the `CADisplayLink` frame timestamp and the tap time from `UITouch.timestamp`, so drawing and event delays don't get added to the reaction time. Both are checked against the same clock at runtime.
The score comes from the PVT results only, and every part of it can be traced back to the raw numbers. A session that isn't valid gets no score instead of a low one.
A star's twelve rays are that day's twelve responses. Their length is relative to that day's median, so a star shows neither speed nor a grade. Tap one to see that day's score and its evidence.
Once Ursa Minor is full you can start an experiment: pick one thing to change (say, going to bed 30 minutes earlier) and a constellation. The measurements that follow fill it, and when it is full you get a conclusion against your usual measurements. It only says "different" when the difference is larger than your usual spread (the standard deviation), and the screen says that this rule is provisional and does not prove a cause.
HRV (HealthKit) and hand tremor (CoreMotion) are shown for reference only and are not in the score. Everything stays on the device.

**Stack**: SwiftUI · SwiftData · Swift Charts · HealthKit · CoreMotion · String Catalog
Tests: core 155 / app 42 / UI 44 (the accessibility audit runs in light, dark and at the largest text size), run in CI on every pull request.

**Status**: v1.0 is finished. v2, "my own night sky", is in development: every valid measurement becomes a star, and every experiment you choose becomes a constellation. The plan is in [`docs/ROADMAP.md`](docs/ROADMAP.md) (in Korean).
The stars, the home sky, choosing an experiment and finishing a constellation with its conclusion already work. Drawing your own constellation, sleep data, reminders and widgets are not built yet.
I don't have an iPhone, so it is not verified on a real device (simulator only), and display/touch latency is not calibrated.
The design docs are in Korean: [`docs/`](docs/)

---

## 라이선스

[MIT](LICENSE)

## 개발자

권이건 (Kwon Leegun) · [@2daKaizen-gun](https://github.com/2daKaizen-gun)
