import SwiftUI
import SwiftData
import PhotosUI

/// Opened from the profile icon on the home screens. A parent can edit their profile,
/// change the PIN, or delete everything the app has saved on this phone.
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

                // Labels stay visible after typing; the grey hint alone would disappear.
                LabeledContent("Name") {
                    TextField("Name", text: $name, prompt: Text("Optional"))
                        .textContentType(.name)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Email") {
                    TextField("Email", text: $email, prompt: Text("Optional"))
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .multilineTextAlignment(.trailing)
                }
            }

            Section {
                Button("Change PIN") { showingChangePIN = true }
            }

            Section {
                Button("Delete all data", role: .destructive) { showingDeletePIN = true }
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
            } footer: {
                Text("Permanently removes your account, every goal, chore, and the approval history from this device.")
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }

            Section {
                NavigationLink("3D model credits") { ModelCreditsView() }
            } header: {
                Text("About")
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }

            #if DEBUG
            Section {
                Button("Reset app", role: .destructive, action: wipeEverything)
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
            } header: {
                Text("Debug")
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            } footer: {
                Text("DEBUG builds only — lets us re-test onboarding without reinstalling.")
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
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

/// The parent's photo (or a placeholder) with "Add photo" or "Change photo" under it.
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

/// Credits for the 3D goal models. Most are CC BY, so we must credit the authors.
private struct ModelCreditsView: View {
    var body: some View {
        List {
            Section {
                ForEach(GoalItem.catalog) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name).font(.headline)
                        Text("by \(item.author ?? "Unknown") · \(item.license ?? "")")
                            .font(.subheadline)
                            .foregroundStyle(DesignSystem.Colors.secondaryText)
                        if let source = item.source {
                            // Plain text, not a link: apps in the Kids category can't send people
                            // to the web without a parental gate.
                            Text(source)
                                .font(.caption)
                                .foregroundStyle(DesignSystem.Colors.secondaryText)
                                .textSelection(.enabled)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } footer: {
                Text("Models were converted, recoloured and resized for this app.")
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }
        }
        .navigationTitle("3D model credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Asks for the PIN before the "delete everything" warning, so a kid can't wipe the app.
private struct DeleteDataPINSheet: View {
    var onVerified: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollingScreen {
            VStack(spacing: 24) {
                Spacer()
                Text("Enter your PIN to continue")
                    .font(DesignSystem.Typography.headline(22))
                    .foregroundStyle(DesignSystem.Colors.navyText)
                PINEntryView(verify: PINStore.verify, onSuccess: onVerified)
                Spacer()
                Button { dismiss() } label: { Text("Cancel").frame(minWidth: 88, minHeight: DesignSystem.Metrics.minTapTarget).contentShape(Rectangle()) }
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.primaryBlue)
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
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
