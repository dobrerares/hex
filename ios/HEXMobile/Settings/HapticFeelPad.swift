import SwiftUI

/// Settings › Keyboard › Haptics' feel pad: one dot on a plane, strength up the side and
/// sharpness along the bottom (a dull thud at the left to a crisp click at the right), with
/// Light, Medium and Strong marked where the old picker put them. Dragging plays the key tap
/// as it goes; Test plays a short burst, as a typed word feels.
struct HapticFeelPad: View {
    let feel: KeyHapticFeel
    let onChange: (KeyHapticFeel) -> Void

    @State private var dragging: KeyHapticFeel?
    @State private var lastPlayed: (feel: KeyHapticFeel, at: Date)?
    @State private var driver = CoreHapticsKeyTickDriver()
    @ScaledMetric(relativeTo: .body) private var padHeight: CGFloat = 176
    @ScaledMetric(relativeTo: .body) private var dotSize: CGFloat = 24

    /// How often dragging plays a tap, and how far the dot moves before it plays again.
    private static let playInterval: TimeInterval = 0.07
    private static let playDistance = 0.04
    /// Test's burst: a five-letter word's taps.
    private static let burst = 5
    private static let burstGap: TimeInterval = 0.11

    private var shown: KeyHapticFeel { dragging ?? feel }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "Feel"))
                    .font(.body)
                    .foregroundStyle(HexTheme.textBase)
                Spacer(minLength: 8)
                Text(readout)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(HexTheme.textMuted)
            }

            pad
                .frame(height: padHeight)

            HStack {
                Label(String(localized: "Thud"), systemImage: "chevron.left")
                Spacer()
                Text(String(localized: "Sharpness"))
                Spacer()
                Label(String(localized: "Click"), systemImage: "chevron.right")
                    .labelStyle(TrailingIconLabelStyle())
            }
            .font(.caption)
            .foregroundStyle(HexTheme.textFaint)

            Button(action: playBurst) {
                Label(String(localized: "Test"), systemImage: "hand.tap")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(HexTheme.textBase)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "Plays a few key taps at this feel"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .onAppear { driver.prepare() }
        .onDisappear { driver.tearDown() }
    }

    private var readout: String {
        String(localized: "Strength \(percent(shown.intensity)) · Sharpness \(percent(shown.sharpness))")
    }

    private func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }

    // MARK: - The plane

    private var pad: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let dot = point(for: shown, in: size)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.035))
                grid(in: size)
                RadialGradient(
                    colors: [HexTheme.success.opacity(0.28), .clear],
                    center: UnitPoint(x: dot.x / max(size.width, 1), y: dot.y / max(size.height, 1)),
                    startRadius: 0,
                    endRadius: max(size.width, size.height) * 0.45
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .allowsHitTesting(false)

                axisLabel(String(localized: "Strong"), systemImage: "chevron.up")
                    .padding(8)
                axisLabel(String(localized: "Light"), systemImage: "chevron.down")
                    .padding(8)
                    .frame(maxHeight: .infinity, alignment: .bottomLeading)

                ForEach(KeyHapticStrength.allCases, id: \.self) { preset in
                    presetMark(preset, at: point(for: KeyHapticFeel(preset), in: size))
                }

                Circle()
                    .fill(HexTheme.bgContrast)
                    .overlay(Circle().stroke(HexTheme.success, lineWidth: 3))
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
                    .frame(width: dotSize, height: dotSize)
                    .position(dot)
                    .allowsHitTesting(false)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(HexTheme.borderStrong, lineWidth: 1)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in drag(to: feel(at: value.location, in: size)) }
                    .onEnded { value in finish(at: feel(at: value.location, in: size)) }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "Haptic feel"))
            .accessibilityValue(readout)
            .accessibilityAdjustableAction { direction in
                let step = direction == .increment ? 0.1 : -0.1
                finish(at: KeyHapticFeel(intensity: feel.intensity + step, sharpness: feel.sharpness))
            }
            .accessibilityAction(named: String(localized: "Sharper")) {
                finish(at: KeyHapticFeel(intensity: feel.intensity, sharpness: feel.sharpness + 0.1))
            }
            .accessibilityAction(named: String(localized: "Duller")) {
                finish(at: KeyHapticFeel(intensity: feel.intensity, sharpness: feel.sharpness - 0.1))
            }
        }
    }

    private func grid(in size: CGSize) -> some View {
        Path { path in
            for fraction in [0.25, 0.5, 0.75] {
                path.move(to: CGPoint(x: size.width * fraction, y: 0))
                path.addLine(to: CGPoint(x: size.width * fraction, y: size.height))
                path.move(to: CGPoint(x: 0, y: size.height * fraction))
                path.addLine(to: CGPoint(x: size.width, y: size.height * fraction))
            }
        }
        .stroke(HexTheme.borderWeak, lineWidth: 1)
        .allowsHitTesting(false)
    }

    private func axisLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption)
            .foregroundStyle(HexTheme.textFaint)
            .allowsHitTesting(false)
    }

    private func presetMark(_ preset: KeyHapticStrength, at point: CGPoint) -> some View {
        VStack(spacing: 2) {
            Circle()
                .stroke(HexTheme.textMuted, lineWidth: 1.5)
                .frame(width: 10, height: 10)
            Text(preset.label)
                .font(.caption2)
                .foregroundStyle(HexTheme.textMuted)
                .fixedSize()
        }
        .position(x: point.x, y: point.y + 9)
        .allowsHitTesting(false)
    }

    // MARK: - Geometry

    /// Room kept at the plane's edges so the dot stays whole.
    private var inset: CGFloat { dotSize / 2 + 2 }

    private func point(for feel: KeyHapticFeel, in size: CGSize) -> CGPoint {
        let width = max(size.width - 2 * inset, 1), height = max(size.height - 2 * inset, 1)
        let strength = KeyHapticFeel.intensityRange
        let y = (feel.intensity - strength.lowerBound) / (strength.upperBound - strength.lowerBound)
        return CGPoint(x: inset + width * feel.sharpness, y: inset + height * (1 - y))
    }

    private func feel(at point: CGPoint, in size: CGSize) -> KeyHapticFeel {
        let width = max(size.width - 2 * inset, 1), height = max(size.height - 2 * inset, 1)
        let strength = KeyHapticFeel.intensityRange
        let x = Double((point.x - inset) / width)
        let y = 1 - Double((point.y - inset) / height)
        return KeyHapticFeel(
            intensity: strength.lowerBound + y * (strength.upperBound - strength.lowerBound),
            sharpness: x
        )
    }

    // MARK: - Playing

    private func drag(to feel: KeyHapticFeel) {
        dragging = feel
        let now = Date()
        if let last = lastPlayed {
            let moved = abs(last.feel.intensity - feel.intensity) + abs(last.feel.sharpness - feel.sharpness)
            guard moved >= Self.playDistance, now.timeIntervalSince(last.at) >= Self.playInterval else { return }
        }
        play(feel)
    }

    private func finish(at feel: KeyHapticFeel) {
        dragging = nil
        lastPlayed = nil
        play(feel)
        onChange(feel)
    }

    private func play(_ feel: KeyHapticFeel) {
        lastPlayed = (feel, Date())
        driver.tick(feel: feel)
    }

    private func playBurst() {
        let feel = feel
        for index in 0..<Self.burst {
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.burstGap * Double(index)) {
                driver.tick(feel: feel)
            }
        }
    }
}

/// A label with its icon after the title ("Click ›").
private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
        }
    }
}
