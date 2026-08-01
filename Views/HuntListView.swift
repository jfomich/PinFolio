import SwiftUI
import SwiftData
import PhotosUI

struct HuntListView: View {
    @Query(sort: \Pin.dateAdded, order: .reverse) private var pins: [Pin]
    @Environment(\.modelContext) private var context

    @State private var showAddHunt = false
    @State private var completing: Pin?

    private var hunting: [Pin] { pins.filter { !$0.isCollected } }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.paper.ignoresSafeArea()

                if hunting.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            ForEach(hunting) { pin in
                                WantedCard(
                                    pin: pin,
                                    onFound: { completing = pin },
                                    onDelete: { delete(pin) }
                                )
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("On the Hunt")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddHunt = true } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                    .accessibilityLabel("Start a new hunt")
                }
            }
            .sheet(isPresented: $showAddHunt) { AddHuntView() }
            .sheet(item: $completing) { pin in
                AddPinFlowView(mode: .completeHunt(pin))
            }
        }
    }

    private func delete(_ pin: Pin) {
        withAnimation {
            context.delete(pin)
            try? context.save()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Text("🔭").font(.system(size: 60))
            Text("No pins on the hunt")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.ink)
            Text("Missed a grail at a con? Add it here\nso you never forget the chase.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
            Button {
                showAddHunt = true
            } label: {
                Label("Start a hunt", systemImage: "binoculars.fill")
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

// MARK: - Wanted card

struct WantedCard: View {
    let pin: Pin
    var onFound: () -> Void
    var onDelete: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("· WANTED ·")
                .font(.system(size: 13, weight: .black, design: .rounded))
                .tracking(3)
                .foregroundStyle(Theme.inkSoft)

            HStack(spacing: 14) {
                referenceThumb
                VStack(alignment: .leading, spacing: 6) {
                    Text(pin.name)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    if !pin.maker.isEmpty {
                        Text("by \(pin.maker)")
                            .font(.subheadline)
                            .foregroundStyle(Theme.inkSoft)
                    }
                    if !pin.origin.isEmpty {
                        Label(pin.origin, systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(Theme.inkSoft)
                    }
                    RarityBadge(rarity: pin.rarity, compact: true)
                }
                Spacer()
            }

            HStack {
                Button {
                    onFound()
                } label: {
                    Label("Found it!", systemImage: "party.popper.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Menu {
                    Button(role: .destructive) { onDelete() } label: {
                        Label("Give up the hunt", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .padding(10)
                        .background(Circle().fill(Color.white))
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 0.99, green: 0.96, blue: 0.90))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Theme.inkSoft.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [10, 7]))
        )
    }

    private var referenceThumb: some View {
        Group {
            if let data = pin.referenceData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .frame(width: 76, height: 76)
                    .overlay(Text("❓").font(.title))
            }
        }
        .rotationEffect(.degrees(pin.tilt / 2))
        .shadow(color: .black.opacity(0.1), radius: 3, y: 2)
    }
}

// MARK: - Add a hunt

struct AddHuntView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var name = ""
    @State private var maker = ""
    @State private var origin = ""
    @State private var rarity: Rarity = .limited
    @State private var notes = ""
    @State private var pickedItem: PhotosPickerItem?
    @State private var referenceImage: UIImage?

    var body: some View {
        NavigationStack {
            Form {
                Section("The one that got away") {
                    TextField("Pin name", text: $name)
                    TextField("Maker / artist", text: $maker)
                    TextField("Where it got away (con, drop, shop…)", text: $origin)
                }
                Section("Rarity") {
                    RarityPicker(selection: $rarity)
                        .listRowBackground(Color.clear)
                }
                Section("Reference photo (optional)") {
                    PhotosPicker(selection: $pickedItem, matching: .images) {
                        HStack(spacing: 12) {
                            if let referenceImage {
                                Image(uiImage: referenceImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 56, height: 56)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            } else {
                                Image(systemName: "photo.badge.plus").font(.title2)
                            }
                            Text(referenceImage == nil ? "Add a photo to spot it later" : "Change photo")
                        }
                    }
                }
                Section("Notes") {
                    TextField("Trade leads, price, booth number…", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Start a Hunt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: pickedItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        referenceImage = UIImage(data: data)
                    }
                }
            }
        }
    }

    private func save() {
        let pin = Pin(
            name: name.trimmingCharacters(in: .whitespaces),
            maker: maker,
            origin: origin,
            rarity: rarity,
            notes: notes,
            isCollected: false
        )
        if let referenceImage {
            pin.referenceData = referenceImage.jpegData(compressionQuality: 0.8)
        }
        context.insert(pin)
        try? context.save()
        dismiss()
    }
}
