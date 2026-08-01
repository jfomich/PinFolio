import SwiftUI
import SwiftData
import PhotosUI

struct AddPinFlowView: View {
    enum Mode {
        case newPin
        case completeHunt(Pin)
    }

    let mode: Mode

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Query private var allPins: [Pin]

    @State private var pickedItem: PhotosPickerItem?
    @State private var sourceImage: UIImage?
    @State private var sticker: UIImage?
    @State private var isCutting = false
    @State private var cutoutFailed = false
    @State private var showCamera = false

    @State private var name = ""
    @State private var maker = ""
    @State private var origin = ""
    @State private var rarity: Rarity = .common
    @State private var notes = ""

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    private var isHuntCompletion: Bool {
        if case .completeHunt = mode { return true }
        return false
    }

    private var canSave: Bool {
        sticker != nil && !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    photoSection
                    if sticker != nil {
                        detailsSection
                    }
                }
                .padding()
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(isHuntCompletion ? "You found it!" : "New Pin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Collect!") { save() }
                        .font(.headline)
                        .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { image in
                    sourceImage = image
                    Task { await cutOut(image) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: pickedItem) { _, newValue in
                guard let newValue else { return }
                Task {
                    if let data = try? await newValue.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        sourceImage = image
                        await cutOut(image)
                    }
                }
            }
            .onAppear(perform: prefill)
        }
    }

    // MARK: - Photo section

    @ViewBuilder
    private var photoSection: some View {
        VStack(spacing: 14) {
            if let sticker {
                StickerPreview(image: sticker)
                HStack(spacing: 12) {
                    if cutoutFailed {
                        Label("Used the full photo", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(Theme.inkSoft)
                    }
                    Button {
                        retake()
                    } label: {
                        Label("Different photo", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(.bordered)
                }
            } else if isCutting {
                VStack(spacing: 12) {
                    if let sourceImage {
                        Image(uiImage: sourceImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 260)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .opacity(0.5)
                    }
                    ProgressView("Cutting out your pin…")
                        .font(.subheadline)
                }
                .padding(.vertical, 12)
            } else {
                emptyPhotoPrompt
            }
        }
    }

    private var emptyPhotoPrompt: some View {
        VStack(spacing: 16) {
            Text("📸✂️").font(.system(size: 44))
            Text("Snap your pin on a plain background\nand it becomes a die-cut sticker")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
            HStack(spacing: 12) {
                if cameraAvailable {
                    Button {
                        showCamera = true
                    } label: {
                        Label("Camera", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                PhotosPicker(selection: $pickedItem, matching: .images) {
                    Label("Library", systemImage: "photo.on.rectangle.angled")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color.white.opacity(0.55)))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Theme.inkSoft.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
        )
    }

    // MARK: - Details section

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            FieldRow(icon: "tag.fill", placeholder: "Pin name", text: $name)
            FieldRow(icon: "paintbrush.pointed.fill", placeholder: "Maker / artist", text: $maker)
            FieldRow(icon: "party.popper.fill", placeholder: "Where you got it (con, event, shop…)", text: $origin)
            VStack(alignment: .leading, spacing: 8) {
                Text("RARITY")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(Theme.inkSoft)
                RarityPicker(selection: $rarity)
            }
            FieldRow(icon: "note.text", placeholder: "Notes", text: $notes, axis: .vertical)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 24).fill(.white.opacity(0.7)))
    }

    // MARK: - Logic

    private func prefill() {
        if case .completeHunt(let pin) = mode {
            name = pin.name
            maker = pin.maker
            origin = pin.origin
            rarity = pin.rarity
            notes = pin.notes
        }
    }

    private func retake() {
        sticker = nil
        sourceImage = nil
        pickedItem = nil
        cutoutFailed = false
    }

    private func cutOut(_ image: UIImage) async {
        isCutting = true
        cutoutFailed = false
        defer { isCutting = false }
        do {
            sticker = try await StickerMaker.makeSticker(from: image)
        } catch {
            sticker = StickerMaker.roundedFallback(from: image)
            cutoutFailed = true
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard let sticker, !trimmedName.isEmpty else { return }
        let pngData = StickerMaker.downscaled(sticker).pngData()
        let nextIndex = (allPins.filter(\.isCollected).map(\.sortIndex).max() ?? -1) + 1

        let celebrated: Pin
        switch mode {
        case .newPin:
            let pin = Pin(
                name: trimmedName, maker: maker, origin: origin,
                rarity: rarity, notes: notes,
                isCollected: true, sortIndex: nextIndex
            )
            pin.stickerData = pngData
            context.insert(pin)
            celebrated = pin

        case .completeHunt(let pin):
            pin.name = trimmedName
            pin.maker = maker
            pin.origin = origin
            pin.rarity = rarity
            pin.notes = notes
            pin.stickerData = pngData
            pin.isCollected = true
            pin.dateCollected = .now
            pin.sortIndex = nextIndex
            celebrated = pin
        }

        try? context.save()
        dismiss()

        // Let the sheet slide away, then throw the party.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            withAnimation(.easeIn(duration: 0.25)) {
                appState.celebrationPin = celebrated
            }
        }
    }
}

// MARK: - Small pieces

struct StickerPreview: View {
    let image: UIImage
    @State private var wobble = false

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .frame(maxHeight: 280)
            .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
            .rotationEffect(.degrees(wobble ? 2.5 : -2.5))
            .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: wobble)
            .onAppear { wobble = true }
            .padding(.vertical, 8)
    }
}

struct FieldRow: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var axis: Axis = .horizontal

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Theme.raspberry)
                .frame(width: 22)
                .padding(.top, 2)
            TextField(placeholder, text: $text, axis: axis)
                .lineLimit(axis == .vertical ? 1...4 : 1...1)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.paper))
    }
}

struct RarityPicker: View {
    @Binding var selection: Rarity

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Rarity.allCases) { rarity in
                Button {
                    withAnimation(.snappy) { selection = rarity }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: rarity.icon)
                        Text(rarity.rawValue)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(selection == rarity ? AnyShapeStyle(rarity.gradient) : AnyShapeStyle(Color.white))
                    )
                    .foregroundStyle(selection == rarity ? .white : Theme.inkSoft)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(selection == rarity ? .clear : Theme.inkSoft.opacity(0.25), lineWidth: 1.5)
                    )
                    .scaleEffect(selection == rarity ? 1.04 : 1)
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}
