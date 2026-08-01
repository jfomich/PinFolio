import SwiftUI
import UIKit

struct CollectCelebrationView: View {
    let pin: Pin
    var onDone: () -> Void

    @State private var showSticker = false
    @State private var showStamp = false
    @State private var showDetails = false

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [pin.rarity.color.opacity(0.55), Color.black.opacity(0.82)],
                center: .center, startRadius: 40, endRadius: 500
            )
            .ignoresSafeArea()
            .onTapGesture { onDone() }

            ConfettiView(colors: pin.rarity.confetti)

            VStack(spacing: 22) {
                Spacer()

                if let data = pin.stickerData, let ui = UIImage(data: data) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 280, maxHeight: 280)
                        .shadow(color: .black.opacity(0.35), radius: 16, y: 10)
                        .scaleEffect(showSticker ? 1 : 0.1)
                        .rotationEffect(.degrees(showSticker ? pin.tilt : -30))
                }

                Text("COLLECTED!")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: pin.rarity.color, radius: 0, x: 3, y: 3)
                    .rotationEffect(.degrees(-6))
                    .scaleEffect(showStamp ? 1 : 3)
                    .opacity(showStamp ? 1 : 0)

                if showDetails {
                    VStack(spacing: 8) {
                        Text(pin.name)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        RarityBadge(rarity: pin.rarity)
                        Text(pin.rarity.flavor)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                Spacer()

                Button {
                    onDone()
                } label: {
                    Text("Into the binder!")
                        .font(.headline)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(.white))
                        .foregroundStyle(Theme.ink)
                }
                .opacity(showDetails ? 1 : 0)
                .padding(.bottom, 40)
            }
            .padding()
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.55, dampingFraction: 0.55)) { showSticker = true }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.45)) { showStamp = true }
            withAnimation(.easeOut(duration: 0.4).delay(0.9)) { showDetails = true }
        }
    }
}

// MARK: - Confetti

struct ConfettiView: View {
    struct Particle {
        var x: Double        // relative start x (0...1)
        var vx: Double       // pts/sec drift
        var vy: Double       // pts/sec fall
        var size: Double
        var spin: Double     // radians/sec
        var color: Color
        var delay: Double
        var isCircle: Bool
    }

    private let particles: [Particle]
    private let startDate = Date()

    init(colors: [Color]) {
        self.particles = (0..<90).map { _ in
            Particle(
                x: .random(in: 0.05...0.95),
                vx: .random(in: -60...60),
                vy: .random(in: 120...340),
                size: .random(in: 7...14),
                spin: .random(in: -6...6),
                color: colors.randomElement() ?? .white,
                delay: .random(in: 0...0.6),
                isCircle: Bool.random()
            )
        }
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(startDate)
                for p in particles {
                    let life = t - p.delay
                    guard life > 0 else { continue }
                    let y = -20 + p.vy * life + 60 * life * life
                    guard y < size.height + 30 else { continue }
                    let x = p.x * size.width + p.vx * life + 14 * sin(life * 3 + p.x * 10)

                    var ctx = context
                    ctx.translateBy(x: x, y: y)
                    ctx.rotate(by: .radians(p.spin * life))
                    let rect = CGRect(
                        x: -p.size / 2, y: -p.size / 2,
                        width: p.size,
                        height: p.isCircle ? p.size : p.size * 0.55
                    )
                    let path = p.isCircle
                        ? Path(ellipseIn: rect)
                        : Path(roundedRect: rect, cornerRadius: 2)
                    ctx.fill(path, with: .color(p.color))
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
