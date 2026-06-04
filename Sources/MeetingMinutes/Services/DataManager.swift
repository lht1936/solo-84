import Foundation

class DataManager {
    private let fileManager = FileManager.default
    private let appDirectory: URL
    private let projectsFile: URL
    private let meetingsFile: URL
    
    init() {
        let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        appDirectory = documentsDirectory.appendingPathComponent("MeetingMinutes", isDirectory: true)
        projectsFile = appDirectory.appendingPathComponent("projects.json")
        meetingsFile = appDirectory.appendingPathComponent("meetings.json")
        
        createAppDirectoryIfNeeded()
    }
    
    private func createAppDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: appDirectory.path) {
            try? fileManager.createDirectory(at: appDirectory, withIntermediateDirectories: true)
        }
    }
    
    func loadProjects() -> [Project] {
        load(from: projectsFile) ?? []
    }
    
    func saveProjects(_ projects: [Project]) {
        save(projects, to: projectsFile)
    }
    
    func loadMeetings() -> [Meeting] {
        load(from: meetingsFile) ?? []
    }
    
    func saveMeetings(_ meetings: [Meeting]) {
        save(meetings, to: meetingsFile)
    }
    
    private func load<T: Decodable>(from url: URL) -> T? {
        guard fileManager.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(T.self, from: data) else {
            return nil
        }
        return decoded
    }
    
    private func save<T: Encodable>(_ items: T, to url: URL) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        encoder.dateEncodingStrategy = .iso8601
        
        if let data = try? encoder.encode(items) {
            try? data.write(to: url)
        }
    }
    
    func getAppDirectory() -> URL {
        return appDirectory
    }
    
    func getProjectDirectory(for project: Project) -> URL {
        let projectDir = appDirectory.appendingPathComponent(project.id.uuidString, isDirectory: true)
        if !fileManager.fileExists(atPath: projectDir.path) {
            try? fileManager.createDirectory(at: projectDir, withIntermediateDirectories: true)
        }
        return projectDir
    }
}
