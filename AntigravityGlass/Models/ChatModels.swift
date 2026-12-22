import Foundation

struct ChatAttachment: Identifiable, Hashable, Sendable {
    let id: String
    let filename: String
    let isImage: Bool
    let data: Data?

    init(
        id: String = UUID().uuidString,
        filename: String,
        isImage: Bool,
        data: Data? = nil
    ) {
        self.id = id
        self.filename = filename
        self.isImage = isImage
        self.data = data
    }
}

struct ChatApprovalRequest: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let commandPreview: String
    let domSelectorID: String

    init(
        id: String = UUID().uuidString,
        title: String,
        commandPreview: String,
        domSelectorID: String = ""
    ) {
        self.id = id
        self.title = title
        self.commandPreview = commandPreview
        self.domSelectorID = domSelectorID
    }
}

struct ChatMessage: Identifiable, Equatable, Sendable {
    enum Role: String, Equatable, Sendable {
        case user
        case assistant
        case system
    }

    let id: String
    let role: Role
    var text: String
    var timestamp: Date
    var modelName: String?
    var isStreaming: Bool
    var activityLabel: String?
    var attachments: [ChatAttachment]
    var approvalRequest: ChatApprovalRequest?

    init(
        id: String = UUID().uuidString,
        role: Role,
        text: String,
        timestamp: Date = Date(),
        modelName: String? = nil,
        isStreaming: Bool = false,
        activityLabel: String? = nil,
        attachments: [ChatAttachment] = [],
        approvalRequest: ChatApprovalRequest? = nil
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.timestamp = timestamp
        self.modelName = modelName
        self.isStreaming = isStreaming
        self.activityLabel = activityLabel
        self.attachments = attachments
        self.approvalRequest = approvalRequest
    }
}

struct ConversationSummary: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let preview: String
    let updatedLabel: String
    let href: String?
    let isActive: Bool
    let status: String?

    init(
        id: String = UUID().uuidString,
        title: String,
        preview: String = "",
        updatedLabel: String = "",
        href: String? = nil,
        isActive: Bool = false,
        status: String? = nil
    ) {
        self.id = id
        self.title = title
        self.preview = preview
        self.updatedLabel = updatedLabel
        self.href = href
        self.isActive = isActive
        self.status = status
    }
}

enum RemoteConnectionState: Equatable, Sendable {
    case connecting
    case needsSignIn
    case connected
    case offline(String)

    var label: String {
        switch self {
        case .connecting:
            return "Connecting"
        case .needsSignIn:
            return "Sign in required"
        case .connected:
            return "Connected"
        case .offline:
            return "Offline"
        }
    }

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}
