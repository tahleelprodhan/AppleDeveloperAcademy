import SwiftUI
import SwiftData
import PhotosUI

/// Reached from the profile icon on Welcome/Goals. Lets a parent edit their own profile,
/// change the PIN, or wipe every bit of data this app has stored on the device.
struct AccountSettingsView: View {
    let parent: ParentAccount

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name: String
    @State private var email: String
    @State private var photoData: Data?
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var showingChangePIN = false
    @State private var showingPINChanged = false
    @State private var showingDeletePIN = false
    @State private var showingDeleteConfirm = false

    init(parent: ParentAccount) {
        self.parent = parent
        _name = State(initialValue: parent.name)
        _email = State(initialValue: parent.email)
        _photoData = State(initialValue: parent.photo)
    }

    var body: some View {
        Form {
            Section {
                let currentPhoto = photoData
                HStack {
                    Spacer()
                    PhotosPicker(selection: $photoPickerItem, matching: .images) {
                        ParentAvatarLabel(photoData: currentPhoto)
                    }
                    Spacer()
                }
                .onChange(of: photoPickerItem) { _, newItem in
                    Task {
                        if let data = try? await newItem?.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            photoData = ImageCompression.jpegData(from: image, maxDimension: 400)
                        }
                    }
                }

                TextField("Name (optional)", text: $name)
                    .textContentType(.name)
                TextField("Email (optional)", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
            }

            Section {
                Button("Change PIN") { showingChangePIN = true }
            }

            Section {
                Button("Delete all data", role: .destructive) { showingDeletePIN = true }
            } footer: {
                Text("Permanently removes your account, every goal, chore, and the approval history from this device.")
            }

            Section("About") {
                NavigationLink("3D model credits") { ModelCreditsView() }
            }

            #if DEBUG
            Section {
                Button("Reset app", role: .destructive, action: wipeEverything)
            } header: {
                Text("Debug")
            } footer: {
                Text("DEBUG builds only — lets us re-test onboarding without reinstalling.")
            }
            #endif
        }
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Done") {
                    saveProfile()
                    dismiss()
                }
            }
        }
        .navigationDestination(isPresented: $showingChangePIN) {
            ChangePINView(onComplete: {
                showingChangePIN = false
                showingPINChanged = true
            })
        }
        .toast(isPresented: $showingPINChanged, message: "PIN changed")
        .sheet(isPresented: $showingDeletePIN) {
            DeleteDataPINSheet(onVerified: {
                showingDeletePIN = false
                showingDeleteConfirm = true
            })
        }
        .alert("Delete all data?", isPresented: $showingDeleteConfirm) {
            Button("Delete", role: .destructive, action: wipeEverything)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This can't be undone.")
        }
    }

    private func saveProfile() {
        parent.name = name
        parent.email = email
        parent.photo = photoData
    }

    private func wipeEverything() {
        try? modelContext.delete(model: Goal.self)
        try? modelContext.delete(model: ParentAccount.self)
        PINStore.deleteAll()
        dismiss()
    }
}

/// The parent's photo (or a placeholder) with "Change photo" under it.
private struct ParentAvatarLabel: View {
    let photoData: Data?

    var body: some View {
        VStack(spacing: 8) {
            Group {
                if let photoData, let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage).resizable().scaledToFill()
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .foregroundStyle(DesignSystem.Colors.primaryBlue.opacity(0.4))
                }
            }
            .frame(width: 80, height: 80)
            .clipShape(Circle())
            Text(photoData == nil ? "Add photo" : "Change photo").font(.caption.bold())
        }
    }
}

/// Credits for the 3D goal models, required by their CC BY licenses.
private struct ModelCreditsView: View {
    var body: some View {
        List {
            Section {
                ForEach(GoalItem.catalog) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name).font(.headline)
                        Text("by \(item.author ?? "Unknown") · \(item.license ?? "")")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let source = item.source, let url = URL(string: source) {
                            Link(source, destination: url).font(.caption)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } footer: {
                Text("Models were converted, recoloured and resized for this app.")
            }
        }
        .navigationTitle("3D model credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A lightweight PIN gate shown before the destructive "delete everything" alert.
private struct DeleteDataPINSheet: View {
    var onVerified: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Enter your PIN to continue")
                .font(DesignSystem.Typography.headline(22))
                .foregroundStyle(DesignSystem.Colors.navyText)
            PINEntryView(verify: PINStore.verify, onSuccess: onVerified)
            Spacer()
            Button("Cancel") { dismiss() }
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    NavigationStack {
        AccountSettingsView(parent: ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
    }
    .modelContainer(SampleData.container)
}
