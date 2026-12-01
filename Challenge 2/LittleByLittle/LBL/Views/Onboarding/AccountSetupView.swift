import SwiftUI
import SwiftData
import PhotosUI

/// Screen 01: the only account the app ever creates — the parent's. If onboarding was
/// interrupted after this screen but before a PIN was set, we edit that same account
/// instead of creating a duplicate.
struct AccountSetupView: View {
    var onNext: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query private var existingParents: [ParentAccount]

    @State private var name = ""
    @State private var email = ""
    @State private var photoData: Data?
    @State private var photoPickerItem: PhotosPickerItem?

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && isValidEmail(email)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                PhotosPicker(selection: $photoPickerItem, matching: .images) {
                    VStack(spacing: 8) {
                        avatar
                        Text("Add photo")
                            .font(.subheadline.bold())
                            .foregroundStyle(DesignSystem.Colors.primaryBlue)
                    }
                }
                .onChange(of: photoPickerItem) { _, newItem in
                    Task {
                        if let data = try? await newItem?.loadTransferable(type: Data.self) {
                            photoData = data
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 20) {
                    labeledField(title: "Name") {
                        TextField("Your name", text: $name)
                            .textContentType(.name)
                    }
                    labeledField(title: "Email") {
                        TextField("name@email.com", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }

                Spacer(minLength: 24)

                PrimaryButton(title: "Next", isEnabled: isValid, action: save)
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .onAppear(perform: loadExistingParentIfAny)
    }

    private var avatar: some View {
        Group {
            if let photoData, let uiImage = UIImage(data: photoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .foregroundStyle(DesignSystem.Colors.primaryBlue.opacity(0.4))
            }
        }
        .frame(width: 96, height: 96)
        .clipShape(Circle())
    }

    private func labeledField(title: String, @ViewBuilder field: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            field()
                .padding(14)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))
        }
    }

    private func loadExistingParentIfAny() {
        guard let parent = existingParents.first else { return }
        name = parent.name
        email = parent.email
        photoData = parent.photo
    }

    private func save() {
        if let parent = existingParents.first {
            parent.name = name
            parent.email = email
            parent.photo = photoData
        } else {
            let parent = ParentAccount(name: name, email: email, photo: photoData)
            modelContext.insert(parent)
        }
        onNext()
    }

    private func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^\S+@\S+\.\S+$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }
}

#Preview {
    NavigationStack {
        AccountSetupView(onNext: {})
    }
    .modelContainer(SampleData.container)
}
