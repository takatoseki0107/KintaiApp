import SwiftUI
import UIKit
import PhotosUI

struct ProfileSettingsView: View {
    @AppStorage(StorageKey.profileName) private var profileName = ""
    @AppStorage(StorageKey.profileEmail) private var profileEmail = ""
    @AppStorage(StorageKey.profileImage) private var profileImage: Data?
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        ScreenScaffold(title: "プロフィール設定", showsBack: true) {
            Form {
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 12) {
                            AvatarView(imageData: profileImage, size: 92)
                            HStack(spacing: 16) {
                                PhotosPicker(selection: $photoItem, matching: .images) {
                                    Text("アイコン変更").fontWeight(.bold)
                                }
                                if profileImage != nil {
                                    Button("猫に戻す") { profileImage = nil }
                                        .foregroundStyle(Palette.subText)
                                }
                            }
                            .font(.subheadline)
                            .buttonStyle(.borderless)
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("基本情報") {
                    LabeledContent("名前") {
                        TextField("未登録", text: $profileName)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("メールアドレス") {
                        TextField("mail@example.com", text: $profileEmail)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
            }
            .ivoryForm()
            .contentMargins(.top, 20, for: .scrollContent)
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    profileImage = ImageResizer.jpeg(from: data, maxSide: 300)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { ProfileSettingsView() }
}
