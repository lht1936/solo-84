import Foundation

struct Meeting: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var date: Date
    var projectID: UUID?
    var audioURL: URL?
    var transcript: String
    var keywords: [String]
    var todoItems: [TodoItem]
    var participants: [String]
    var duration: TimeInterval
    
    init(id: UUID = UUID(), title: String, date: Date = Date(), projectID: UUID? = nil, audioURL: URL? = nil, transcript: String = "", keywords: [String] = [], todoItems: [TodoItem] = [], participants: [String] = [], duration: TimeInterval = 0) {
        self.id = id
        self.title = title
        self.date = date
        self.projectID = projectID
        self.audioURL = audioURL
        self.transcript = transcript
        self.keywords = keywords
        self.todoItems = todoItems
        self.participants = participants
        self.duration = duration
    }
}

struct TodoItem: Identifiable, Codable, Hashable {
    let id: UUID
    var content: String
    var isCompleted: Bool
    var assignee: String?
    var deadline: Date?
    
    init(id: UUID = UUID(), content: String, isCompleted: Bool = false, assignee: String? = nil, deadline: Date? = nil) {
        self.id = id
        self.content = content
        self.isCompleted = isCompleted
        self.assignee = assignee
        self.deadline = deadline
    }
}

struct Project: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var description: String
    var createdAt: Date
    
    init(id: UUID = UUID(), name: String, description: String = "", createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.description = description
        self.createdAt = createdAt
    }
}
