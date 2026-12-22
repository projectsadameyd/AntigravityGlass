import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct NativeComposerBar: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var speechManager: SpeechRecognizerManager

    @Binding var text: String
    @Binding var attachments: [ChatAttachment]
    var isGenerating: Bool
    var isFocused: FocusState<Bool>.Binding

    let onSend: () -> Void
    let onStop: () -> Void

    @State private var showPhotoPicker = false
    @State private var showFileImporter = false
    @State private var pickedPhotoItem: PhotosPickerItem?

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attachments.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !attachments.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(attachments) { att in
                            ZStack(alignment: .topTrailing) {
                                if att.isImage, let data = att.data, let img = UIImage(data: data) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 56, height: 56)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                } else {
                                    HStack(spacing: 5) {
                                        Image(systemName: "doc.fill")
                                            .font(.system(size: 12))
                                            .foregroundStyle(settings.accentHighlightColor)
                                        Text(att.filename)
                                            .font(.system(size: 12, design: settings.fontDesign))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color.white.opacity(0.10))
                                    )
                                }

                                Button {
                                    attachments.removeAll { $0.id == att.id }
                                    HapticManager.selection(enabled: settings.hapticsEnabled)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(.white, Color.black.opacity(0.75))
                                }
                                .offset(x: 5, y: -5)
                            }
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 4)
                }
            }

            if let speechError = speechManager.errorMessage {
                Text(speechError)
                    .font(.system(size: 11, design: settings.fontDesign))
                    .foregroundStyle(Color.red.opacity(0.9))
                    .padding(.horizontal, 6)
            }

            HStack(alignment: .bottom, spacing: 8) {
                Menu {
                    Button {
                        showPhotoPicker = true
                    } label: {
                        Label("Photo Library", systemImage: "photo.on.rectangle")
                    }
                    Button {
                        showFileImporter = true
                    } label: {
                        Label("Choose File", systemImage: "doc.badge.plus")
                    }
                    if let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                        Button {
                            if text.isEmpty {
                                text = pasted
                            } else {
                                text += "\n" + pasted
                            }
                            HapticManager.selection(enabled: settings.hapticsEnabled)
                        } label: {
                            Label("Paste Text", systemImage: "doc.on.clipboard")
                        }
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.86))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                }
                .accessibilityLabel("Attach media or file")

                TextField("Message Antigravity…", text: $text, axis: .vertical)
                    .font(.system(size: 15, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .tint(settings.accentHighlightColor)
                    .lineLimit(1...5)
                    .focused(isFocused)
                    .submitLabel(.send)
                    .onSubmit {
                        if canSend && !isGenerating {
                            onSend()
                        }
                    }
                    .padding(.vertical, 7)

                Button {
                    HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                    speechManager.toggleRecording { transcript in
                        text = transcript
                    }
                } label: {
                    Image(systemName: speechManager.isRecording ? "stop.circle.fill" : "mic.fill")
                        .font(.system(size: speechManager.isRecording ? 22 : 16, weight: .semibold))
                        .foregroundStyle(
                            speechManager.isRecording
                                ? Color.red.opacity(0.95)
                                : Color.white.opacity(0.76)
                        )
                        .frame(width: 34, height: 34)
                }
                .accessibilityLabel(speechManager.isRecording ? "Stop dictation" : "Start voice dictation")

                Button {
                    HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                    if isGenerating {
                        onStop()
                    } else if canSend {
                        speechManager.stopRecording()
                        onSend()
                    }
                } label: {
                    Image(systemName: isGenerating ? "stop.fill" : "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 34, height: 34)
                        .background(
                            Circle()
                                .fill(
                                    isGenerating
                                        ? Color.white.opacity(0.22)
                                        : (canSend ? settings.accentColor : Color.white.opacity(0.12))
                                )
                        )
                }
                .disabled(!isGenerating && !canSend)
                .accessibilityLabel(isGenerating ? "Stop generating" : "Send message")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: max(0.76, settings.glassIntensity),
                in: RoundedRectangle(cornerRadius: 26, style: .continuous),
                interactive: true
            )
        }
        .padding(.horizontal, 14)
        .photosPicker(isPresented: $showPhotoPicker, selection: $pickedPhotoItem, matching: .images)
        .onChange(of: pickedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    let attachment = ChatAttachment(filename: "Image.jpg", isImage: true, data: data)
                    attachments.append(attachment)
                }
                pickedPhotoItem = nil
            }
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.item]) { result in
            if case .success(let url) = result {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let data = try? Data(contentsOf: url)
                attachments.append(
                    ChatAttachment(
                        filename: url.lastPathComponent,
                        isImage: false,
                        data: data
                    )
                )
            }
        }
    }
}
