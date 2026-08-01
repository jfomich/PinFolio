import SwiftUI

// These views are rendered offscreen with ImageRenderer, so they use fixed
// frames and explicit (non-lazy) layout to guarantee everything draws.

struct PinCardShareView: View {
    let pin: Pin

    var body: some View {
        VStack(spacing: 18) {
            Text("· PIN COLLECTED ·")
                .font(.system(size: 15, weight: .black, design: .rounded))
                .tracking(4)
                .foregroundStyle(Theme.inkSoft)

            if let data = pin.stickerData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 280, height: 280)
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
                    .rotationEffect(.degrees(pin.tilt))
            }

            VStack(spacing: 8) {
                Text(pin.name)
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                if !pin.maker.isEmpty {
                    Text("by \(pin.maker)")
                        .font(.system(size: 16, design: .rounded))
                        .foregroundStyle(Theme.inkSoft)
                }
                RarityBadge(rarity: pin.rarity)
                if !pin.origin.isEmpty {
                    Label(pin.origin, systemImage: "mappin.and.ellipse")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(Theme.inkSoft)
                }
                if let date = pin.dateCollected {
                    Text(date.formatted(date: .long, time: .omitted))
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Theme.inkSoft.opacity(0.8))
                }
            }

            Text("📌 PinFolio")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.inkSoft.opacity(0.6))
                .padding(.top, 6)
        }
        .padding(30)
        .frame(width: 420)
        .background(Theme.paper)
        .foregroundStyle(Theme.ink)
    }
}

struct BinderPageShareView: View {
    let pins: [Pin]
    let pageNumber: Int
    let totalPins: Int

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("My Pin Binder")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                Spacer()
                Text("Page \(pageNumber)")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
            }

            VStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 14) {
                        ForEach(0..<3, id: \.self) { col in
                            slot(index: row * 3 + col)
                        }
                    }
                }
            }

            HStack {
                Text("\(totalPins) pins and counting")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
                Spacer()
                Text("📌 PinFolio")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.inkSoft.opacity(0.7))
            }
        }
        .padding(26)
        .frame(width: 520)
        .background(Theme.paper)
        .foregroundStyle(Theme.ink)
    }

    private func slot(index: Int) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color(white: 0.85), lineWidth: 1)
                )
            if index < pins.count,
               let data = pins[index].stickerData,
               let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFit()
                    .padding(10)
                    .rotationEffect(.degrees(pins[index].tilt))
            }
        }
        .frame(width: 138, height: 138)
    }
}
