import SwiftUI
import SwiftData

/// Three-step tag programming flow per design §04 + build plan §6.
///
///   Step 1 — Prep (description + "What is NFC?" link)
///   Step 2 — Scan (drives NFCService.programNewTag; handles error states)
///   Step 3 — Name (nickname entry + Save)
struct TagProgrammingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    enum Step: Hashable { case prep, scan, name }
    @State private var step: Step = .prep
    @State private var nfcService = NFCService()
    @State private var scanError: NFCServiceError?
    @State private var writtenUUID: UUID?
    @State private var nickname: String = ""
    @State private var isScanning = false
    @State private var pendingOverwriteURI: String?

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                Group {
                    switch step {
                    case .prep: PrepStep(onContinue: { step = .scan; beginScan() })
                    case .scan: ScanStep(
                        error: scanError,
                        isScanning: isScanning,
                        pendingOverwriteURI: pendingOverwriteURI,
                        onRetry: { beginScan() },
                        onOverwrite: { beginScan(force: true) }
                    )
                    case .name: NameStep(
                        uuid: writtenUUID ?? UUID(),
                        nickname: $nickname,
                        onSave: { save() }
                    )
                    }
                }
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
            Spacer(minLength: 0)
            footer
        }
        .background(DesignColor.bg.ignoresSafeArea())
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            CircleButton(
                style: step == .name ? .dark : .light,
                icon: AnyView(headerIcon)
            ) {
                if step == .scan { step = .prep } else { dismiss() }
            }
            Spacer()
            EyebrowText(text: "Step \(stepNumber) of 3")
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 22)
        .padding(.top, 14)
        .padding(.bottom, 14)
    }

    private var headerIcon: some View {
        Group {
            switch step {
            case .prep: AppIcon.close(size: 18)
            case .scan: AppIcon.chevLeft(size: 16)
            case .name: AppIcon.check(size: 16)
            }
        }
    }

    private var stepNumber: Int {
        switch step { case .prep: 1; case .scan: 2; case .name: 3 }
    }

    // MARK: - Footer

    private var footer: some View {
        Group {
            switch step {
            case .prep:
                PrimaryButton(title: "Continue") {
                    step = .scan
                    beginScan()
                }
            case .scan:
                VStack(spacing: 10) {
                    if let err = scanError, case .alreadyProgrammed = err {
                        PrimaryButton(title: "Overwrite", style: .destructive) {
                            beginScan(force: true)
                        }
                        PrimaryButton(title: "Use a different tag", style: .ghost) {
                            beginScan()
                        }
                    } else {
                        PrimaryButton(
                            title: isScanning ? "Scanning…" : "Hold tag to scan",
                            disabled: isScanning
                        ) {
                            beginScan()
                        }
                    }
                }
            case .name:
                PrimaryButton(title: "Save tag", disabled: nickname.trimmingCharacters(in: .whitespaces).isEmpty) {
                    save()
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 36)
    }

    // MARK: - Scan logic

    private func beginScan(force: Bool = false) {
        scanError = nil
        pendingOverwriteURI = nil
        isScanning = true
        Task { @MainActor in
            do {
                let id = try await nfcService.programNewTag(force: force)
                writtenUUID = id
                step = .name
            } catch let err as NFCServiceError {
                if case .alreadyProgrammed(let uri) = err {
                    pendingOverwriteURI = uri
                }
                scanError = err
            } catch {
                scanError = .writeFailed(underlying: error)
            }
            isScanning = false
        }
    }

    private func save() {
        guard let id = writtenUUID else { return }
        let tag = NFCTag(id: id, nickname: nickname.trimmingCharacters(in: .whitespaces))
        context.insert(tag)
        try? context.save()
        dismiss()
    }
}

// MARK: - Step views

private struct PrepStep: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Grab a blank\nNFC tag.")
                .font(.system(size: 44, weight: .heavy))
                .tracking(-2)
                .lineSpacing(-4)
                .padding(.horizontal, 24)
                .padding(.top, 10)

            Text("NTAG215 stickers work best. About $0.50 each on Amazon, sold in packs of 10.")
                .font(.system(size: 15))
                .foregroundStyle(DesignColor.muted)
                .lineSpacing(2)
                .padding(.horizontal, 26)
                .padding(.top, 18)
                .frame(maxWidth: 320, alignment: .leading)

            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(DesignColor.ink)
                    .frame(width: 36, height: 36)
                    .overlay(AppIcon.tag(size: 16).foregroundStyle(DesignColor.bg))
                VStack(alignment: .leading, spacing: 2) {
                    Text("What is NFC?")
                        .font(.system(size: 14, weight: .semibold))
                    Text("1-minute explainer")
                        .font(.system(size: 12))
                        .foregroundStyle(DesignColor.muted)
                }
                Spacer()
                AppIcon.chevRight(size: 14)
                    .foregroundStyle(DesignColor.muted)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .cardStyle()
            .padding(.horizontal, 16)
            .padding(.top, 28)
        }
    }
}

private struct ScanStep: View {
    let error: NFCServiceError?
    let isScanning: Bool
    let pendingOverwriteURI: String?
    let onRetry: () -> Void
    let onOverwrite: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text(headline)
                .font(.system(size: 32, weight: .heavy))
                .tracking(-1)
                .multilineTextAlignment(.center)
                .lineSpacing(-2)
                .padding(.horizontal, 36)
                .padding(.top, 30)

            Text(detail)
                .font(.system(size: 14))
                .foregroundStyle(DesignColor.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .padding(.horizontal, 40)
                .padding(.top, 14)
                .frame(maxWidth: 320)

            PulsingTagRing()
                .padding(.top, 42)
                .padding(.bottom, 20)
        }
    }

    private var headline: String {
        guard let error else { return "Hold the tag near\nthe top of your iPhone." }
        switch error {
        case .readOnly: return "This tag is locked."
        case .alreadyProgrammed: return "Tag already programmed."
        case .sessionCancelled, .noTag: return "Didn't pick anything up."
        case .unavailable: return "NFC isn't available."
        default: return "Couldn't write the tag."
        }
    }

    private var detail: String {
        guard let error else {
            return "iOS will draw its own scanner sheet. Keep the tag steady until it beeps."
        }
        switch error {
        case .readOnly:
            return "Some stickers ship write-protected. Try a different blank NTAG215."
        case .alreadyProgrammed:
            return "This tag is already in use. Overwrite it or use a different one."
        case .sessionCancelled, .noTag:
            return "Hold the tag flat against the top edge of your iPhone and try again."
        default:
            return error.localizedDescription
        }
    }
}

private struct NameStep: View {
    let uuid: UUID
    @Binding var nickname: String
    let onSave: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Tag written.")
                .font(.system(size: 44, weight: .heavy))
                .tracking(-2)
                .lineSpacing(-4)
                .padding(.horizontal, 24)
                .padding(.top, 10)
            Text("Name it.")
                .font(.system(size: 44, weight: .heavy))
                .tracking(-2)
                .foregroundStyle(DesignColor.muted2)
                .padding(.horizontal, 24)

            Text("Pick a name that tells you where it is. You'll see this in the alarm editor.")
                .font(.system(size: 14))
                .foregroundStyle(DesignColor.muted)
                .lineSpacing(2)
                .padding(.horizontal, 26)
                .padding(.top, 18)

            VStack(alignment: .leading, spacing: 6) {
                EyebrowText(text: "Nickname")
                TextField("Bathroom mirror", text: $nickname)
                    .font(.system(size: 17, weight: .semibold))
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(onSave)
                    .onAppear { focused = true }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .cardStyle()
            .padding(.horizontal, 16)
            .padding(.top, 28)

            HStack(spacing: 6) {
                Text("Tag ID ·")
                Text(uuid.uuidString)
                    .font(.system(size: 11, weight: .regular, design: .monospaced))
                    .foregroundStyle(DesignColor.ink2)
            }
            .font(.system(size: 12))
            .foregroundStyle(DesignColor.muted)
            .padding(.horizontal, 22)
            .padding(.top, 14)
        }
    }
}
