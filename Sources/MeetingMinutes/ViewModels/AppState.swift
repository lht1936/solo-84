import SwiftUI
import Combine

class AppState: ObservableObject {
    @Published var projects: [Project] = []
    @Published var meetings: [Meeting] = []
    @Published var selectedProject: Project?
    @Published var selectedMeeting: Meeting?
    @Published var showingNewProject = false
    @Published var showingAudioImporter = false
    @Published var isTranscribing = false
    @Published var transcriptionProgress: Double = 0
    
    private let speechService = SpeechRecognitionService()
    private let nlpService = NLPService()
    private let dataManager = DataManager()
    
    init() {
        loadData()
        if projects.isEmpty {
            addSampleData()
        }
    }
    
    func createNewMeeting() {
        let meeting = Meeting(title: "新会议 \(Date().formatted(date: .abbreviated, time: .shortened))")
        meetings.insert(meeting, at: 0)
        selectedMeeting = meeting
        saveData()
    }
    
    func addProject(name: String, description: String) {
        let project = Project(name: name, description: description)
        projects.append(project)
        saveData()
    }
    
    func deleteProject(_ project: Project) {
        projects.removeAll { $0.id == project.id }
        if selectedProject?.id == project.id {
            selectedProject = nil
        }
        saveData()
    }
    
    func deleteMeeting(_ meeting: Meeting) {
        meetings.removeAll { $0.id == meeting.id }
        if selectedMeeting?.id == meeting.id {
            selectedMeeting = nil
        }
        saveData()
    }
    
    func importAudio(url: URL, for meeting: Meeting) {
        guard let index = meetings.firstIndex(where: { $0.id == meeting.id }) else { return }
        meetings[index].audioURL = url
        selectedMeeting = meetings[index]
        saveData()
    }
    
    @MainActor
    func transcribeAudio(for meeting: Meeting) async {
        guard let audioURL = meeting.audioURL,
              let index = meetings.firstIndex(where: { $0.id == meeting.id }) else { return }
        
        isTranscribing = true
        transcriptionProgress = 0
        
        do {
            let transcript = try await speechService.transcribeAudio(url: audioURL) { progress in
                Task { @MainActor in
                    self.transcriptionProgress = progress
                }
            }
            
            meetings[index].transcript = transcript
            meetings[index].keywords = nlpService.extractKeywords(from: transcript)
            meetings[index].todoItems = nlpService.extractTodoItems(from: transcript)
            meetings[index].duration = await speechService.getAudioDuration(url: audioURL)
            
            selectedMeeting = meetings[index]
            saveData()
        } catch {
            print("转写错误: \(error)")
        }
        
        isTranscribing = false
    }
    
    func updateMeeting(_ meeting: Meeting) {
        guard let index = meetings.firstIndex(where: { $0.id == meeting.id }) else { return }
        meetings[index] = meeting
        selectedMeeting = meetings[index]
        saveData()
    }
    
    func generateMarkdown(for meeting: Meeting) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy年MM月dd日 HH:mm"
        
        var markdown = "# \(meeting.title)\n\n"
        markdown += "**日期**: \(dateFormatter.string(from: meeting.date))\n"
        if let project = projects.first(where: { $0.id == meeting.projectID }) {
            markdown += "**项目**: \(project.name)\n"
        }
        markdown += "**时长**: \(Int(meeting.duration / 60))分\(Int(meeting.duration.truncatingRemainder(dividingBy: 60)))秒\n\n"
        
        if !meeting.participants.isEmpty {
            markdown += "## 参会人员\n"
            for participant in meeting.participants {
                markdown += "- \(participant)\n"
            }
            markdown += "\n"
        }
        
        if !meeting.keywords.isEmpty {
            markdown += "## 关键词\n"
            markdown += meeting.keywords.map { "**\($0)**" }.joined(separator: "、")
            markdown += "\n\n"
        }
        
        if !meeting.todoItems.isEmpty {
            markdown += "## 待办事项\n"
            for todo in meeting.todoItems {
                let checkbox = todo.isCompleted ? "- [x]" : "- [ ]"
                markdown += "\(checkbox) \(todo.content)"
                if let assignee = todo.assignee {
                    markdown += " @\(assignee)"
                }
                if let deadline = todo.deadline {
                    markdown += " 截止: \(dateFormatter.string(from: deadline))"
                }
                markdown += "\n"
            }
            markdown += "\n"
        }
        
        if !meeting.transcript.isEmpty {
            markdown += "## 会议记录\n\n"
            markdown += meeting.transcript
            markdown += "\n"
        }
        
        return markdown
    }
    
    func exportMarkdown(for meeting: Meeting, to url: URL) throws {
        let markdown = generateMarkdown(for: meeting)
        try markdown.write(to: url, atomically: true, encoding: .utf8)
    }
    
    private func loadData() {
        projects = dataManager.loadProjects()
        meetings = dataManager.loadMeetings()
    }
    
    func saveData() {
        dataManager.saveProjects(projects)
        dataManager.saveMeetings(meetings)
    }
    
    private func addSampleData() {
        let project1 = Project(name: "产品研发", description: "产品功能开发和迭代")
        let project2 = Project(name: "市场营销", description: "市场推广和活动策划")
        
        projects = [project1, project2]
        
        let sampleMeeting = Meeting(
            title: "产品需求评审会议",
            date: Date(),
            projectID: project1.id,
            transcript: "今天我们讨论了新功能的需求。张三需要在本周五前完成用户界面设计。李四负责后端API的开发，下周三前完成。我们还需要准备下周的产品演示。请大家务必按时完成各自的任务。另外，下次会议定在下周一上午10点。",
            keywords: ["需求评审", "界面设计", "API开发", "产品演示"],
            todoItems: [
                TodoItem(content: "完成用户界面设计", assignee: "张三", deadline: Calendar.current.date(byAdding: .day, value: 3, to: Date())),
                TodoItem(content: "完成后端API开发", assignee: "李四", deadline: Calendar.current.date(byAdding: .day, value: 5, to: Date())),
                TodoItem(content: "准备下周产品演示")
            ],
            participants: ["张三", "李四", "王五"],
            duration: 1800
        )
        
        meetings = [sampleMeeting]
        saveData()
    }
}
