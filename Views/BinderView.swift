import SwiftUI
import SwiftData

struct BinderView: View {
    @Query(sort: \Pin.sortIndex) private var pins: [Pin]
    @Environment(\.modelContext) private var context

    @State private var page = 0
    @State private var showAdd = false
    @State private var swapMode = false
    @State private var firstSwapPick: Pin?
    @State private var selectedPin: Pin?
    @State private var shareImage: ShareImage?

    private let slotsPerPage = 9

    private var collected: [Pin] { pins.filter(\.isCollected) }
    private var pageCount: Int { max(1, Int(ceil(Double(collected.count) / Double(slotsPerPage)))) }
    private var limitedCount: Int { collected.filter { $0.rarity == .limited }.count }
    private var grailCount: Int { collected.filter { $0.rarity == .oneOfOne }.count }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.paper.ignoresSafeArea()

                VStack(spacing: 10) {
                    if collected.isEmpty {
                        emptyState
                    } else {
                        statsHeader

                        TabView(selection: $page) {
                            ForEach(0..<pageCount, id: \.self) { index in
                                BinderPageView(
                                    pins: pinsForPage(index),
                                    slots: slotsPerPage,
                                    swapMode: swapMode,
                                    firstPick: firstSwapPick,
                                    onTap: { handleTap($0) },
                                    onEmptyTap: { if !swapMode { showAdd = true } }
                                )
                                .padding(.horizontal, 16)
                                .tag(index)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))

                        pageFooter
                    }
                }
            }
            .navigationTitle("Pin Binder")
            .toolbar { toolbarContent }
            .sheet(isPresented: $showAdd) { AddPinFlowView(mode: .newPin) }
            .sheet(item: $selectedPin) { PinDetailView(pin: $0) }
            .sheet(item: $shareImage) { item in
                ActivityView(items: [item.image])
            }
            .onChange(of: pageCount) { _, newCount in
                if page >= newCount { page = max(0, newCount - 1) }
            }
        }
    }

    // MARK: - Pieces

    private var statsHeader: some View {
        HStack(spacing: 10) {
            StatChip(count: collected.count, label: collected.count == 1 ? "pin" : "pins", color: Theme.raspberry)
            StatChip(count: limitedCount, label: "limited", color: Rarity.limited.color)
            StatChip(count: grailCount, label: grailCount == 1 ? "grail" : "grails", color: Rarity.oneOfOne.color)
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private var pageFooter: some View {
        VStack(spacing: 6) {
            if swapMode {
                Text(firstSwapPick == nil ? "Tap a pin to move…" : "Now tap where it should go")
                    .font(.caption)
                    .foregroundStyle(Theme.raspberry)
            }
            Text("Page \(page + 1) of \(pageCount)")
                .font(.caption2)
                .foregroundStyle(Theme.inkSoft)
        }
        .padding(.bottom, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("📌").font(.system(size: 64))
            Text("Your binder is empty")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.ink)
            Text("Snap a photo of a pin and it becomes\na die-cut sticker on your first page.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
            Button {
                showAdd = true
            } label: {
                Label("Collect your first pin", systemImage: "camera.fill")
                    .font(.headline)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            Spacer()
            Spacer()
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if !collected.isEmpty {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    withAnimation {
                        swapMode.toggle()
                        firstSwapPick = nil
                    }
                } label: {
                    Image(systemName: swapMode ? "checkmark.circle.fill" : "arrow.triangle.2.circlepath")
                }
                .accessibilityLabel(swapMode ? "Done rearranging" : "Rearrange pins")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { sharePage() } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Share this page")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button { showAdd = true } label: {
                Image(systemName: "plus.circle.fill").font(.title3)
            }
            .accessibilityLabel("Collect a new pin")
        }
    }

    // MARK: - Logic

    private func pinsForPage(_ index: Int) -> [Pin] {
        let start = index * slotsPerPage
        let end = min(start + slotsPerPage, collected.count)
        guard start < end else { return [] }
        return Array(collected[start..<end])
    }

    private func handleTap(_ pin: Pin) {
        if swapMode {
            if let first = firstSwapPick {
                if first !== pin {
                    withAnimation(.snappy) {
                        let a = first.sortIndex
                        first.sortIndex = pin.sortIndex
                        pin.sortIndex = a
                    }
                    try? context.save()
                }
                firstSwapPick = nil
            } else {
                firstSwapPick = pin
            }
        } else {
            selectedPin = pin
        }
    }

    @MainActor
    private func sharePage() {
        let view = BinderPageShareView(
            pins: pinsForPage(page),
            pageNumber: page + 1,
            totalPins: collected.count
        )
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        if let ui = renderer.uiImage {
            shareImage = ShareImage(image: ui)
        }
    }
}

// MARK: - One binder page

struct BinderPageView: View {
    let pins: [Pin]
    let slots: Int
    let swapMode: Bool
    let firstPick: Pin?
    var onTap: (Pin) -> Void
    var onEmptyTap: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        HStack(spacing: 0) {
            ringBar

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(0..<slots, id: \.self) { slot in
                    if slot < pins.count {
                        PinSlotView(
                            pin: pins[slot],
                            swapMode: swapMode,
                            isPicked: firstPick === pins[slot]
                        )
                        .onTapGesture { onTap(pins[slot]) }
                    } else {
                        EmptySlotView()
                            .onTapGesture { onEmptyTap() }
                    }
                }
            }
            .padding(14)
        }
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        )
    }

    private var ringBar: some View {
        VStack(spacing: 24) {
            ForEach(0..<5, id: \.self) { _ in
                Circle()
                    .fill(Theme.paper)
                    .overlay(Circle().stroke(Color(white: 0.6), lineWidth: 2.5))
                    .frame(width: 14, height: 14)
                    .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
            }
        }
        .frame(maxHeight: .infinity)
        .frame(width: 34)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 22, bottomLeadingRadius: 22)
                .fill(Theme.paperDark)
        )
    }
}

// MARK: - Pocket slots

struct PinSlotView: View {
    let pin: Pin
    let swapMode: Bool
    let isPicked: Bool

    @State private var wiggle = false

    var body: some View {
        ZStack {
            pocket

            if let data = pin.stickerData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFit()
                    .padding(10)
                    .rotationEffect(.degrees(pin.tilt))
                    .shadow(color: .black.opacity(0.15), radius: 3, y: 2)
            }

            if pin.rarity == .oneOfOne {
                VStack {
                    HStack {
                        Spacer()
                        Image(systemName: "crown.fill")
                            .font(.caption2)
                            .foregroundStyle(Rarity.oneOfOne.color)
                            .padding(6)
                    }
                    Spacer()
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .rotationEffect(.degrees(swapMode ? (wiggle ? 1.8 : -1.8) : 0))
        .scaleEffect(isPicked ? 1.08 : 1)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isPicked ? Theme.raspberry : .clear, lineWidth: 3)
        )
        .animation(.snappy, value: isPicked)
        .onChange(of: swapMode) { _, on in
            setWiggle(on)
        }
        .onAppear {
            if swapMode { setWiggle(true) }
        }
    }

    private func setWiggle(_ on: Bool) {
        if on {
            withAnimation(.easeInOut(duration: 0.16).repeatForever(autoreverses: true)) {
                wiggle = true
            }
        } else {
            withAnimation(.default) { wiggle = false }
        }
    }

    /// A clear plastic binder pocket: white base, diagonal sheen, hairline edge.
    private var pocket: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color(white: 0.985))
            .overlay(
                LinearGradient(
                    colors: [.white.opacity(0.55), .clear, .white.opacity(0.18)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            )
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(white: 0.85), lineWidth: 1))
            .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
    }
}

struct EmptySlotView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .strokeBorder(Color(white: 0.82), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(white: 0.97)))
            .overlay(
                Image(systemName: "plus")
                    .font(.caption)
                    .foregroundStyle(Color(white: 0.75))
            )
            .aspectRatio(1, contentMode: .fit)
    }
}
