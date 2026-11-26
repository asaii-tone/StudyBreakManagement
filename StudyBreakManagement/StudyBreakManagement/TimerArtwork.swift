import SwiftUI

enum TimerMotion {
    static let selection = Animation.timingCurve(0.2, 0, 0.38, 0.9, duration: 0.15)
    static let changeMode = Animation.timingCurve(0.2, 0, 0.38, 0.9, duration: 0.24)
    static let reveal = Animation.timingCurve(0, 0, 0.3, 1, duration: 0.4)
    static let advanceDial = Animation.timingCurve(0.28, 0, 0.30, 1, duration: 0.5)
}

struct TimerStatusIcon: View {
    let mode: SessionMode?
    let color: Color
    let animates: Bool

    @State private var beganAt = Date()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animates)) { frame in
            let elapsed = max(0, frame.date.timeIntervalSince(beganAt))
            switch mode {
            case .rest:
                Canvas { context, _ in drawCoffee(in: context, elapsed: elapsed) }
            case .study:
                Canvas { context, _ in drawPencil(in: context, elapsed: elapsed) }
            case nil:
                Image(systemName: "timer").font(.system(size: 17, weight: .regular))
            }
        }
        .frame(width: 36, height: 30)
        .onChange(of: mode) { beganAt = .now }
        .onChange(of: animates) { beganAt = .now }
        .accessibilityHidden(true)
    }

    private func drawCoffee(in context: GraphicsContext, elapsed: TimeInterval) {
        let cup = Path { path in
            path.move(to: CGPoint(x: 8, y: 15))
            path.addLine(to: CGPoint(x: 24, y: 15))
            path.addCurve(to: CGPoint(x: 19, y: 25),
                          control1: CGPoint(x: 23.7, y: 20.5), control2: CGPoint(x: 21.7, y: 25))
            path.addLine(to: CGPoint(x: 13, y: 25))
            path.addCurve(to: CGPoint(x: 8, y: 15),
                          control1: CGPoint(x: 10.3, y: 25), control2: CGPoint(x: 8.3, y: 20.5))
            path.closeSubpath()
        }
        let handleAndSaucer = Path { path in
            path.move(to: CGPoint(x: 24, y: 16.7))
            path.addCurve(to: CGPoint(x: 22.8, y: 22.2),
                          control1: CGPoint(x: 31, y: 14.4), control2: CGPoint(x: 30.2, y: 21.8))
            path.move(to: CGPoint(x: 5.5, y: 26.7))
            path.addQuadCurve(to: CGPoint(x: 26.5, y: 26.7), control: CGPoint(x: 16, y: 29.3))
        }
        context.fill(cup, with: .color(color.opacity(0.08)))
        context.stroke(cup, with: .color(color), style: roundedStroke(1.2))
        context.stroke(handleAndSaucer, with: .color(color), style: roundedStroke(1.1))

        for ribbon in 0..<2 {
            let phaseOffset = ribbon == 0 ? 0.25 : 0.69
            let period = ribbon == 0 ? 3.2 : 3.8
            let phase = animates ? loopPhase(elapsed + period * phaseOffset, period: period) : phaseOffset
            let weight = ease(0, 0.21, phase) * (1 - ease(0.70, 1, phase))
            let x = ribbon == 0 ? 13.6 : 18.9
            let base = CGPoint(x: x, y: 13.1 - 3.0 * phase)
            let tip = CGPoint(x: x + 2.5 * phase - 0.7, y: base.y - 4.9 - 4.6 * phase)
            let steam = Path { path in
                path.move(to: base)
                path.addCurve(to: tip,
                              control1: CGPoint(x: base.x + 3.1, y: base.y - 2.7),
                              control2: CGPoint(x: tip.x - 3.1, y: tip.y + 2.9))
            }
            context.stroke(steam, with: .linearGradient(
                Gradient(stops: [
                    .init(color: color.opacity(0.87 * weight), location: 0),
                    .init(color: color.opacity(0.61 * weight), location: 0.56),
                    .init(color: color.opacity(0.10 * weight), location: 1)
                ]), startPoint: base, endPoint: tip
            ), style: roundedStroke(1.12))
        }
    }

    private func drawPencil(in context: GraphicsContext, elapsed: TimeInterval) {
        let phase = animates ? loopPhase(elapsed, period: 3.5) : 0.38
        let written = ease(0.08, 0.55, phase)
        let lift = ease(0.55, 0.71, phase)
        let returns = ease(0.79, 1, phase)

        let line = Path { path in
            path.move(to: inkPoint(0))
            for segment in 1...14 {
                path.addLine(to: inkPoint(written * Double(segment) / 14))
            }
        }
        context.stroke(line, with: .color(color.opacity(0.56 * (1 - returns))), style: roundedStroke(1.12))

        let tip = inkPoint(written * (1 - returns))
        var hand = context
        hand.translateBy(x: tip.x, y: tip.y - 3.1 * (lift - returns))
        hand.rotate(by: .degrees(7 * (lift - returns)))
        let pencil = Path { path in
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: 1.4, y: -4.5))
            path.addLine(to: CGPoint(x: 12.5, y: -16.5))
            path.addQuadCurve(to: CGPoint(x: 16.2, y: -13.1), control: CGPoint(x: 15.0, y: -17.0))
            path.addLine(to: CGPoint(x: 5.0, y: -1.7))
            path.closeSubpath()
        }
        let details = Path { path in
            path.move(to: CGPoint(x: 10.3, y: -14.2))
            path.addLine(to: CGPoint(x: 13.9, y: -10.9))
            path.move(to: CGPoint(x: 1.3, y: -4.3))
            path.addLine(to: CGPoint(x: 4.7, y: -1.6))
        }
        hand.fill(pencil, with: .color(color.opacity(0.09)))
        hand.stroke(pencil, with: .color(color), style: roundedStroke(1.1))
        hand.stroke(details, with: .color(color.opacity(0.62)), style: roundedStroke(0.8))
    }

    private func inkPoint(_ progress: Double) -> CGPoint {
        CGPoint(x: 6.3 + 11.8 * progress,
                y: 25.3 - 1.8 * sin(2 * .pi * progress) - 2.4 * progress)
    }
}

struct WorkHourglass: View {
    @Environment(\.colorScheme) private var colorScheme

    let progress: Double
    let animates: Bool
    let color: Color
    let width: CGFloat

    private var brass: Color {
        colorScheme == .dark
            ? Color(red: 0.88, green: 0.70, blue: 0.48)
            : Color(red: 0.51, green: 0.35, blue: 0.19)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animates)) { frame in
            Canvas { context, size in
                var context = context
                context.scaleBy(x: size.width / 56, y: size.height / 74)
                let glass = Self.glassOutline
                let sand = GraphicsContext.Shading.linearGradient(
                    Gradient(colors: [brass.opacity(0.54), brass.opacity(0.94)]),
                    startPoint: CGPoint(x: 20, y: 14), endPoint: CGPoint(x: 35, y: 63)
                )
                context.fill(glass, with: .linearGradient(
                    Gradient(colors: [color.opacity(0.15), color.opacity(0.015), color.opacity(0.115)]),
                    startPoint: CGPoint(x: 10, y: 40), endPoint: CGPoint(x: 46, y: 40)
                ))

                var inside = context
                inside.clip(to: glass)
                let surface = 36 - 24 * sqrt(1 - progress)
                let peak = 65 - 20 * sqrt(progress)
                if progress < 1 {
                    let upper = Path { path in
                        path.move(to: CGPoint(x: 10, y: surface))
                        path.addQuadCurve(to: CGPoint(x: 46, y: surface),
                                          control: CGPoint(x: 28, y: surface + 4))
                        path.addLine(to: CGPoint(x: 46, y: 37))
                        path.addLine(to: CGPoint(x: 10, y: 37))
                        path.closeSubpath()
                    }
                    inside.fill(upper, with: sand)
                }
                if progress > 0 {
                    let pile = Path { path in
                        path.move(to: CGPoint(x: 10, y: 66))
                        path.addCurve(to: CGPoint(x: 28, y: peak),
                                      control1: CGPoint(x: 20, y: 65), control2: CGPoint(x: 25.8, y: peak))
                        path.addCurve(to: CGPoint(x: 46, y: 66),
                                      control1: CGPoint(x: 30.2, y: peak), control2: CGPoint(x: 37, y: 65))
                        path.closeSubpath()
                    }
                    inside.fill(pile, with: sand)
                }
                if animates {
                    drawSandFlow(in: inside, until: peak, date: frame.date)
                }

                context.stroke(glass, with: .linearGradient(
                    Gradient(colors: [color.opacity(0.72), color.opacity(0.41), color.opacity(0.69)]),
                    startPoint: CGPoint(x: 10, y: 15), endPoint: CGPoint(x: 47, y: 59)
                ), style: roundedStroke(1.1))
                drawHighlights(in: context)
            }
        }
        .frame(width: width, height: width * 74 / 56)
        .accessibilityHidden(true)
    }

    private func drawSandFlow(in context: GraphicsContext, until peak: Double, date: Date) {
        let strength = min(1, (1 - progress) * 145)
        let thread = Path { path in
            path.move(to: CGPoint(x: 28, y: 36.4))
            path.addLine(to: CGPoint(x: 28.3, y: peak - 1))
        }
        context.stroke(thread, with: .color(brass.opacity(0.30 * strength)), style: roundedStroke(0.65))
        let elapsed = date.timeIntervalSinceReferenceDate
        for grain in 0..<4 {
            let offset = Double(grain)
            let step = loopPhase(elapsed + offset * 0.37, period: 1.29 + offset * 0.12)
            let fall = step * step
            let opacity = strength * ease(0, 0.13, step) * (1 - ease(0.75, 1, step))
            let x = 27.4 + sin(offset * 2.1) * fall * 1.45
            let dot = CGRect(x: x, y: 37 + (peak - 38) * fall, width: 1.2, height: 1.4)
            context.fill(Path(ellipseIn: dot), with: .color(brass.opacity(0.83 * opacity)))
        }
    }

    private func drawHighlights(in context: GraphicsContext) {
        let reflections = Path { path in
            path.move(to: CGPoint(x: 15.4, y: 13.6))
            path.addQuadCurve(to: CGPoint(x: 21.6, y: 26.2), control: CGPoint(x: 16.6, y: 21.1))
            path.move(to: CGPoint(x: 38.8, y: 52.7))
            path.addQuadCurve(to: CGPoint(x: 41.2, y: 62.2), control: CGPoint(x: 40.7, y: 57.4))
        }
        context.stroke(reflections, with: .color(.white.opacity(colorScheme == .dark ? 0.36 : 0.91)),
                       style: roundedStroke(1.25))

        for y in [6.0, 65.0] {
            let cap = Path(roundedRect: CGRect(x: 8, y: y, width: 40, height: 4.8), cornerRadius: 2.2)
            context.fill(cap, with: .linearGradient(
                Gradient(colors: [brass.opacity(0.62), brass.opacity(0.95)]),
                startPoint: CGPoint(x: 12, y: y), endPoint: CGPoint(x: 44, y: y + 4.8)
            ))
            let rim = Path { path in
                path.move(to: CGPoint(x: 12, y: y + 1.0))
                path.addLine(to: CGPoint(x: 44, y: y + 1.0))
            }
            context.stroke(rim, with: .color(.white.opacity(0.33)), style: roundedStroke(0.65))
        }
    }

    private static let glassOutline = Path { path in
        path.move(to: CGPoint(x: 11.5, y: 9.3))
        path.addLine(to: CGPoint(x: 44.5, y: 9.3))
        path.addCurve(to: CGPoint(x: 30.5, y: 34.1),
                      control1: CGPoint(x: 44.5, y: 22.9), control2: CGPoint(x: 37.5, y: 28.2))
        path.addQuadCurve(to: CGPoint(x: 30.5, y: 40.8), control: CGPoint(x: 27.5, y: 37.5))
        path.addCurve(to: CGPoint(x: 44.5, y: 66.7),
                      control1: CGPoint(x: 37.5, y: 47.1), control2: CGPoint(x: 44.5, y: 53.8))
        path.addLine(to: CGPoint(x: 11.5, y: 66.7))
        path.addCurve(to: CGPoint(x: 25.5, y: 40.8),
                      control1: CGPoint(x: 11.5, y: 53.8), control2: CGPoint(x: 18.5, y: 47.1))
        path.addQuadCurve(to: CGPoint(x: 25.5, y: 34.1), control: CGPoint(x: 28.5, y: 37.5))
        path.addCurve(to: CGPoint(x: 11.5, y: 9.3),
                      control1: CGPoint(x: 18.5, y: 28.2), control2: CGPoint(x: 11.5, y: 22.9))
        path.closeSubpath()
    }
}

struct RestTimerDial: View {
    let progress: Double
    let color: Color
    let animates: Bool

    var body: some View {
        ZStack {
            Circle().inset(by: 5).stroke(color.opacity(0.15), lineWidth: 1.1)
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) / 2 - 15
                let marks = Path { path in
                    for mark in 0..<12 {
                        let angle = Double(mark) * .pi / 6
                        let innerRadius = radius - (mark.isMultiple(of: 3) ? 5 : 2.5)
                        path.move(to: CGPoint(x: center.x + sin(angle) * innerRadius,
                                              y: center.y - cos(angle) * innerRadius))
                        path.addLine(to: CGPoint(x: center.x + sin(angle) * radius,
                                                 y: center.y - cos(angle) * radius))
                    }
                }
                context.stroke(marks, with: .color(color.opacity(0.31)), style: roundedStroke(0.9))
            }
            Circle().inset(by: 5).trim(from: 0, to: progress)
                .stroke(AngularGradient(stops: [
                    .init(color: color.opacity(0.35), location: 0),
                    .init(color: color.opacity(0.76), location: 0.46),
                    .init(color: color, location: 1)
                ], center: .center), style: roundedStroke(3.8))
                .rotationEffect(.degrees(-90))
                .animation(animates ? TimerMotion.advanceDial : nil, value: progress)
        }
        .accessibilityHidden(true)
    }
}

struct BreakButtonCue: View {
    let color: Color
    let animates: Bool

    @State private var glow = 0.0
    @State private var hasPulsed = false

    var body: some View {
        Capsule()
            .fill(color.opacity(0.025 + glow * 0.14))
            .overlay {
                Capsule().strokeBorder(color.opacity(0.53 + glow * 0.31), lineWidth: 1)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task(id: animates) {
                glow = 0
                guard animates, !hasPulsed else { return }
                hasPulsed = true
                do {
                    try await Task.sleep(for: .milliseconds(220))
                    for _ in 0..<2 {
                        withAnimation(.easeInOut(duration: 0.66)) { glow = 1 }
                        try await Task.sleep(for: .milliseconds(660))
                        withAnimation(.easeInOut(duration: 0.94)) { glow = 0 }
                        try await Task.sleep(for: .milliseconds(1_240))
                    }
                } catch {
                    return
                }
            }
    }
}

private func roundedStroke(_ width: CGFloat) -> StrokeStyle {
    StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
}

private func loopPhase(_ elapsed: TimeInterval, period: TimeInterval) -> Double {
    elapsed.truncatingRemainder(dividingBy: period) / period
}

private func ease(_ start: Double, _ end: Double, _ value: Double) -> Double {
    let position = min(1, max(0, (value - start) / (end - start)))
    return position * position * (3 - 2 * position)
}
