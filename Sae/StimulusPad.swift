import SwiftUI

/// 자극 패드 — PVT 자극을 보여주고 응답 터치를 받는 **유일한** 뷰. 타이밍 랩과 테스트 화면이 함께 쓴다.
///
/// 측정에 직접 닿는 뷰라 구현을 한 벌만 둔다. 두 화면이 각자 그리면 한쪽만 바뀌어도 "검증한 화면"과
/// "사용자가 쓰는 화면"의 측정 조건이 갈라진다(제1조 3항).
///
/// 표시는 **색 플래그 토글 하나**뿐이고, 탭은 저수준 경로(`TouchCatcher`)로 받는다.
/// 애니메이션을 명시적으로 끈다(`animation(nil)`): 페이드·스케일이 끼면 "자극이 켜진 시각"이
/// 흐려져 온셋 기준이 무너진다(제1조 1항, timing-engine §6). 레이아웃도 바뀌지 않게
/// 크기를 고정해, 자극 프레임에서 레이아웃 패스가 돌지 않도록 한다.
///
/// ## 모양: 남색 면 위의 원 하나
/// 대기 = 테두리만 있는 원, 자극 = 시안으로 꽉 찬 원. 켜지는 순간 원 안쪽이 면(#0E1A2B)에서 시안(#5FD3E6)으로
/// 바뀌어 밝기 대비가 9.94:1이다(이전 초록 채움은 대기 회색과 1.74:1). 색만이 아니라 **채움 유무**도 바뀌어,
/// 색을 구별하기 어려운 사람에게도 켜짐이 보인다. 자극 위 글자 「탭!」은 남색으로 9.94:1(이전 초록 위 흰 글자 약 2:1).
/// 원과 글자의 프레임은 대기와 자극에서 같고, 바뀌는 것은 채움색·테두리색·글자 내용뿐이다.
///
/// 패드 면은 모드와 상관없이 같은 남색이다 — 자극의 대비가 라이트/다크 설정에 따라 달라지지 않는다.
///
/// ## 탭은 원 밖에서도 받는다
/// `TouchCatcher`는 원이 아니라 **패드 전체**를 덮는다. 원만 받으면 원을 살짝 빗나간 응답이 무응답(lapse)으로
/// 기록돼, 반응 속도가 아니라 조준을 재게 된다.
struct StimulusPad: View {
    /// 자극이 켜져 있는가 — `PVTSessionRunner.isStimulusVisible`.
    let isStimulusVisible: Bool
    /// 고정 높이(pt). 화면마다 크기는 달라도 **한 세션 안에서는 바뀌지 않는다.**
    let height: CGFloat
    /// 원 둘레에 그릴 진행 점(끝난 회차 / 전체). 없으면 그리지 않는다(타이밍 랩).
    ///
    /// 끝난 회차는 trial이 **닫힐 때**(자극이 꺼진 뒤) 늘어난다. 자극이 켜지는 프레임에는 바뀌지 않는다.
    var progress: (completed: Int, total: Int)? = nil
    /// 터치 다운 한 건 — 응답 시각은 `UITouch.timestamp`(timing-engine §4).
    let onTouchDown: (TouchSample) -> Void

    /// 원 지름 — 패드 높이에서 정하므로 세션 안에서는 고정이다.
    private var diameter: CGFloat { min(height * 0.6, 240) }

    var body: some View {
        RoundedRectangle(cornerRadius: SaeTheme.Radius.card)
            .fill(SaeTheme.Night.ground)
            .frame(height: height)
            .overlay {
                ZStack {
                    if let progress { progressDots(progress) }
                    Circle()
                        .fill(isStimulusVisible ? SaeTheme.Palette.stimulus : Color.clear)
                        .overlay {
                            Circle().strokeBorder(
                                isStimulusVisible ? SaeTheme.Palette.stimulus : SaeTheme.Night.idleStroke,
                                lineWidth: 3
                            )
                        }
                        .overlay {
                            // 대기 중에는 빈 글자. 글자 상자 크기는 고정이라 내용이 바뀌어도 레이아웃이 돌지 않는다.
                            (isStimulusVisible ? Text("stimulus.tap") : Text(verbatim: ""))
                                .font(.title.weight(.heavy))
                                .foregroundStyle(SaeTheme.Palette.onStimulus)
                                .frame(width: diameter * 0.8, height: diameter * 0.5)
                                .minimumScaleFactor(0.5)
                        }
                        .frame(width: diameter, height: diameter)
                }
                .animation(nil, value: isStimulusVisible)
                .allowsHitTesting(false)
            }
            .overlay {
                TouchCatcher(onTouchDown: onTouchDown)
                    .accessibilityIdentifier("touchCatcher")
            }
    }

    /// 원 둘레의 점 — 끝난 회차는 달빛, 남은 회차는 어두운 점. VoiceOver에는 "3 / 12"로 읽힌다.
    private func progressDots(_ progress: (completed: Int, total: Int)) -> some View {
        let radius = diameter / 2 + 18
        return ZStack {
            ForEach(0..<progress.total, id: \.self) { index in
                let angle = Angle.degrees(-90 + 360 * Double(index) / Double(max(progress.total, 1)))
                Circle()
                    .fill(index < progress.completed ? SaeTheme.Night.text : SaeTheme.Night.pendingDot)
                    .frame(width: 8, height: 8)
                    .offset(x: radius * cos(angle.radians), y: radius * sin(angle.radians))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(String(
            format: String(localized: "test.progress"), progress.completed, progress.total
        )))
    }
}
