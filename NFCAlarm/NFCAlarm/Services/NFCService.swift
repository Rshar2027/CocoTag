import Foundation
import CoreNFC

enum NFCServiceError: LocalizedError {
    case unavailable
    case sessionCancelled
    case readOnly
    case alreadyProgrammed(existingURIString: String)
    case writeFailed(underlying: Error?)
    case noTag
    case payloadInvalid

    var errorDescription: String? {
        switch self {
        case .unavailable: return "NFC isn't available on this device."
        case .sessionCancelled: return "Scan was cancelled."
        case .readOnly: return "This tag is locked. Try a different blank NTAG215."
        case .alreadyProgrammed: return "Tag already programmed."
        case .writeFailed(let underlying):
            return underlying?.localizedDescription ?? "Couldn't write to the tag."
        case .noTag: return "Didn't pick anything up."
        case .payloadInvalid: return "That tag isn't a CocoTag tag."
        }
    }
}

/// Encapsulates the two NFC operations the app cares about:
///   1. `readTagUUID()` — scan an existing app-programmed tag and return its UUID.
///   2. `programNewTag(force:)` — write a fresh UUID onto a blank tag, or
///      overwrite an existing one if `force` is true.
///
/// All NFC sessions show user-facing `alertMessage` copy per App Store review
/// guidance (build plan §6).
@MainActor
final class NFCService: NSObject {
    static let uriScheme = "nfcalarm"
    static let uriHost = "tag"

    private var session: NFCNDEFReaderSession?

    enum Mode {
        case read
        case write(uuid: UUID, allowOverwrite: Bool)
    }
    private var mode: Mode = .read

    private var readContinuation: CheckedContinuation<UUID, Error>?
    private var writeContinuation: CheckedContinuation<UUID, Error>?

    static var isReadingAvailable: Bool {
        NFCNDEFReaderSession.readingAvailable
    }

    // MARK: Public API

    func readTagUUID() async throws -> UUID {
        guard Self.isReadingAvailable else { throw NFCServiceError.unavailable }
        return try await withCheckedThrowingContinuation { cont in
            self.readContinuation = cont
            self.mode = .read
            startSession(
                alert: "Hold the tag near the top of your iPhone."
            )
        }
    }

    /// Writes a new UUID payload. If the tag already has a CocoTag payload
    /// and `force` is false, throws `.alreadyProgrammed` so the UI can
    /// confirm the overwrite. Returns the UUID that was written.
    func programNewTag(force: Bool = false) async throws -> UUID {
        guard Self.isReadingAvailable else { throw NFCServiceError.unavailable }
        let newID = UUID()
        return try await withCheckedThrowingContinuation { cont in
            self.writeContinuation = cont
            self.mode = .write(uuid: newID, allowOverwrite: force)
            startSession(
                alert: "Hold the tag near the top of your iPhone to write."
            )
        }
    }

    /// Pure helper used by deep-link parsing.
    static func parseTagURI(_ string: String) -> UUID? {
        guard let url = URL(string: string),
              url.scheme == uriScheme,
              url.host == uriHost else { return nil }
        let last = url.lastPathComponent
        return UUID(uuidString: last)
    }

    // MARK: Session lifecycle

    private func startSession(alert: String) {
        let session = NFCNDEFReaderSession(
            delegate: self,
            queue: nil,
            invalidateAfterFirstRead: false
        )
        session.alertMessage = alert
        session.begin()
        self.session = session
    }

    private func finishRead(with result: Result<UUID, Error>) {
        defer {
            self.readContinuation = nil
            self.session = nil
        }
        if let cont = readContinuation {
            switch result {
            case .success(let id): cont.resume(returning: id)
            case .failure(let err): cont.resume(throwing: err)
            }
        }
    }

    private func finishWrite(with result: Result<UUID, Error>) {
        defer {
            self.writeContinuation = nil
            self.session = nil
        }
        if let cont = writeContinuation {
            switch result {
            case .success(let id): cont.resume(returning: id)
            case .failure(let err): cont.resume(throwing: err)
            }
        }
    }
}

// MARK: - NFCNDEFReaderSessionDelegate

extension NFCService: NFCNDEFReaderSessionDelegate {

    nonisolated func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {}

    nonisolated func readerSession(
        _ session: NFCNDEFReaderSession,
        didDetectNDEFs messages: [NFCNDEFMessage]
    ) {
        // This path is only used with `invalidateAfterFirstRead: true`. We use
        // `didDetect tags:` instead, but the delegate requires this method.
    }

    nonisolated func readerSession(
        _ session: NFCNDEFReaderSession,
        didDetect tags: [NFCNDEFTag]
    ) {
        guard let tag = tags.first else {
            session.invalidate(errorMessage: "No tag detected.")
            return
        }

        session.connect(to: tag) { [weak self] connectError in
            guard let self else { return }
            if let connectError {
                session.invalidate(errorMessage: connectError.localizedDescription)
                return
            }
            tag.queryNDEFStatus { status, capacity, statusError in
                if let statusError {
                    session.invalidate(errorMessage: statusError.localizedDescription)
                    return
                }
                Task { @MainActor in
                    self.handleConnectedTag(tag, session: session, status: status, capacity: capacity)
                }
            }
        }
    }

    private func handleConnectedTag(
        _ tag: NFCNDEFTag,
        session: NFCNDEFReaderSession,
        status: NFCNDEFStatus,
        capacity: Int
    ) {
        switch mode {
        case .read:
            tag.readNDEF { message, err in
                if let err {
                    Task { @MainActor in
                        session.invalidate(errorMessage: err.localizedDescription)
                        self.finishRead(with: .failure(err))
                    }
                    return
                }
                guard let message else {
                    Task { @MainActor in
                        session.invalidate(errorMessage: "Empty tag.")
                        self.finishRead(with: .failure(NFCServiceError.payloadInvalid))
                    }
                    return
                }
                if let uuid = Self.extractTagUUID(from: message) {
                    Task { @MainActor in
                        session.alertMessage = "Tag read."
                        session.invalidate()
                        self.finishRead(with: .success(uuid))
                    }
                } else {
                    Task { @MainActor in
                        session.invalidate(errorMessage: "That isn't a CocoTag tag.")
                        self.finishRead(with: .failure(NFCServiceError.payloadInvalid))
                    }
                }
            }

        case .write(let newID, let allowOverwrite):
            if status == .readOnly {
                Task { @MainActor in
                    session.invalidate(errorMessage: "This tag is locked.")
                    self.finishWrite(with: .failure(NFCServiceError.readOnly))
                }
                return
            }

            // Inspect existing payload to decide on overwrite gating.
            tag.readNDEF { existingMessage, _ in
                if !allowOverwrite,
                   let existingMessage,
                   let existingURI = Self.firstURIString(in: existingMessage),
                   existingURI.hasPrefix("\(Self.uriScheme)://\(Self.uriHost)/") {
                    Task { @MainActor in
                        session.invalidate(errorMessage: "Tag already programmed.")
                        self.finishWrite(
                            with: .failure(NFCServiceError.alreadyProgrammed(existingURIString: existingURI))
                        )
                    }
                    return
                }

                guard let payload = NFCNDEFPayload.wellKnownTypeURIPayload(
                    string: "\(Self.uriScheme)://\(Self.uriHost)/\(newID.uuidString)"
                ) else {
                    Task { @MainActor in
                        session.invalidate(errorMessage: "Couldn't build payload.")
                        self.finishWrite(with: .failure(NFCServiceError.writeFailed(underlying: nil)))
                    }
                    return
                }
                let message = NFCNDEFMessage(records: [payload])
                tag.writeNDEF(message) { writeError in
                    if let writeError {
                        Task { @MainActor in
                            session.invalidate(errorMessage: writeError.localizedDescription)
                            self.finishWrite(with: .failure(NFCServiceError.writeFailed(underlying: writeError)))
                        }
                        return
                    }
                    Task { @MainActor in
                        session.alertMessage = "Tag written."
                        session.invalidate()
                        self.finishWrite(with: .success(newID))
                    }
                }
            }
        }
    }

    nonisolated func readerSession(
        _ session: NFCNDEFReaderSession,
        didInvalidateWithError error: Error
    ) {
        let mapped: Error
        if let readerError = error as? NFCReaderError,
           readerError.code == .readerSessionInvalidationErrorUserCanceled {
            mapped = NFCServiceError.sessionCancelled
        } else {
            mapped = error
        }
        Task { @MainActor in
            self.finishRead(with: .failure(mapped))
            self.finishWrite(with: .failure(mapped))
        }
    }

    // MARK: - Payload helpers

    static func extractTagUUID(from message: NFCNDEFMessage) -> UUID? {
        guard let uri = firstURIString(in: message) else { return nil }
        return parseTagURI(uri)
    }

    static func firstURIString(in message: NFCNDEFMessage) -> String? {
        for record in message.records {
            if let url = record.wellKnownTypeURIPayload() {
                return url.absoluteString
            }
        }
        return nil
    }
}
