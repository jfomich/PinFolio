import SwiftUI
import SwiftData

struct PinDetailView: View {
    @Bindable var pin: Pin

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var drag: CGSize = .zero
    @State private var showEdit = false
    @State private var confirmDelete = false
    @State private var shareImage: ShareImage?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    stickerHero
                    infoCard
                }
                .padding()
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(pin.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { shareCard() } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { showEdit = true } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showEdit) { EditPinView(pin: pin) }
            .sheet(item: $shareImage) { item in
                ActivityView(items: [item.image])
            }
            .confirmationDialog(
                "Remove this pin from your binder?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Delete pin", role: .destructive) {
                    dismiss()
                    let doomed = pin
                    let ctx = context
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        ctx.delete(doomed)
                        try? ctx.save()
                    }
                }
            }
        }
    }

    // Drag the sticker around — it tilts in 3D and springs back.
    private var stickerHero: some View {
        Group {
            if let data = pin.stickerData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 300)
                    .shadow(color: .black.opacity(0.2), radius: 12, y: 8)
                    .rotation3DEffect(.degrees(drag.width / 10), axis: (x: 0, y: 1, z: 0))
                    .rotation3DEffect(.degrees(-drag.height / 10), axis: (x: 1, y: 0, z: 0))
                    .gesture(
                        DragGesture()
                            .onChanged { drag = $0.translation }
                            .onEnded { _ in
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
                                    drag = .zero
                                }
                            }
                    )
            }
        }
        .padding(.top, 8)
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                RarityBadge(rarity: pin.rarity)
                Spacer()
            }
            if !pin.maker.isEmpty {
                InfoRow(icon: "paintbrush.pointed.fill", label: "Made by", value: pin.maker)
            }
            if !pin.origin.isEmpty {
                InfoRow(icon: "party.popper.fill", label: "Picked up at", value: pin.origin)
            }
            if let date = pin.dateCollected {
                InfoRow(icon: "calendar", label: "Collected", value: date.formatted(date: .abbreviated, time: .omitted))
            }
            if !pin.notes.isEmpty {
                InfoRow(icon: "note.text", label: "Notes", value: pin.notes)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22).fill(.white.opacity(0.8)))
    }

    @MainActor
    private func shareCard() {
        let renderer = ImageRenderer(content: PinCardShareView(pin: pin))
        renderer.scale = 3
        if let ui = renderer.uiImage {
            shareImage = ShareImage(image: ui)
        }
    }
}

struct InfoRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Theme.raspberry)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(label.uppercased())
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(Theme.inkSoft)
                Text(value)
                    .font(.body)
                    .foregroundStyle(Theme.ink)
            }
        }
    }
}

// MARK: - Edit

struct EditPinView: View {
    @Bindable var pin: Pin
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Pin name", text: $pin.name)
                    TextField("Maker / artist", text: $pin.maker)
                    TextField("Where you got it", text: $pin.origin)
                }
                Section("Rarity") {
                    RarityPicker(selection: Binding(
                        get: { pin.rarity },
                        set: { pin.rarity = $0 }
                    ))
                    .listRowBackground(Color.clear)
                }
                Section("Notes") {
                    TextField("Notes", text: $pin.notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle("Edit Pin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }
}
