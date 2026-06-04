import SwiftUI

struct DetailView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        if let meeting = appState.selectedMeeting {
            MeetingDetailView(meeting: binding(for: meeting))
        } else {
            EmptyStateView()
        }
    }
    
    private func binding(for meeting: Meeting) -> Binding<Meeting> {
        Binding(
            get: {
                guard let index = appState.meetings.firstIndex(where: { $0.id == meeting.id }) else {
                    return meeting
                }
                return appState.meetings[index]
            },
            set: { newValue in
                appState.updateMeeting(newValue)
            }
        )
    }
}

struct EmptyStateView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("选择或创建会议")
                .font(.title)
                .fontWeight(.medium)
            
            Text("从左侧选择一个会议，或创建新的会议记录")
                .foregroundColor(.secondary)
            
            Button("创建新会议") {
                appState.createNewMeeting()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct MeetingDetailView: View {
    @EnvironmentObject var appState: AppState
    @Binding var meeting: Meeting
    @State private var selectedTab = 0
    @State private var showingExport = false
    @State private var newParticipant = ""
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            
            TabView(selection: $selectedTab) {
                transcriptTab
                    .tabItem { Label("转写记录", systemImage: "doc.text") }
                    .tag(0)
                
                todoTab
                    .tabItem { Label("待办事项", systemImage: "checklist") }
                    .tag(1)
                
                previewTab
                    .tabItem { Label("Markdown 预览", systemImage: "eye") }
                    .tag(2)
            }
        }
        .sheet(isPresented: $showingExport) {
            ExportSheet(meeting: meeting)
        }
    }
    
    private var headerView: some View {
        VStack(spacing: 12) {
            HStack {
                TextField("会议标题", text: $meeting.title)
                    .font(.title)
                    .fontWeight(.bold)
                    .textFieldStyle(.plain)
                
                Spacer()
                
                Picker("项目", selection: $meeting.projectID) {
                    Text("无项目").tag(UUID?.none)
                    ForEach(appState.projects) { project in
                        Text(project.name).tag(project.id as UUID?)
                    }
                }
                .frame(width: 150)
                
                DatePicker("", selection: $meeting.date)
                    .labelsHidden()
            }
            
            HStack {
                if let audioURL = meeting.audioURL {
                    Label(audioURL.lastPathComponent, systemImage: "waveform")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if appState.isTranscribing {
                    ProgressView(value: appState.transcriptionProgress) {
                        Text("正在转写...")
                            .font(.caption)
                    }
                    .progressViewStyle(.linear)
                    .frame(width: 200)
                }
                
                Button("导入录音") {
                    appState.showingAudioImporter = true
                }
                .disabled(appState.isTranscribing)
                
                if meeting.audioURL != nil {
                    Button("开始转写") {
                        Task {
                            await appState.transcribeAudio(for: meeting)
                        }
                    }
                    .disabled(appState.isTranscribing || !meeting.transcript.isEmpty)
                }
                
                Button("导出 Markdown") {
                    showingExport = true
                }
                .disabled(meeting.transcript.isEmpty)
            }
            
            if !meeting.keywords.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(meeting.keywords, id: \.self) { keyword in
                            Text(keyword)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(8)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
    }
    
    private var transcriptTab: some View {
        VStack(spacing: 0) {
            HStack {
                Text("参会人员")
                    .font(.headline)
                    .padding(.horizontal)
                
                TextField("添加参会人", text: $newParticipant)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                    .onSubmit {
                        if !newParticipant.isEmpty {
                            meeting.participants.append(newParticipant)
                            newParticipant = ""
                        }
                    }
                
                Spacer()
            }
            .padding(.vertical, 8)
            
            ScrollView {
                HStack {
                    ForEach(meeting.participants, id: \.self) { participant in
                        HStack {
                            Text(participant)
                                .font(.caption)
                            Button(action: {
                                meeting.participants.removeAll { $0 == participant }
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(8)
                    }
                    Spacer()
                }
                .padding(.horizontal)
            }
            .frame(height: 50)
            
            Divider()
            
            TextEditor(text: $meeting.transcript)
                .font(.body)
                .padding()
        }
    }
    
    private var todoTab: some View {
        VStack {
            if meeting.todoItems.isEmpty {
                VStack {
                    Image(systemName: "checklist")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("暂无待办事项")
                        .foregroundColor(.secondary)
                    Text("从转写文本中自动提取，或手动添加")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                List {
                    ForEach($meeting.todoItems) { $todo in
                        TodoItemRow(todo: $todo)
                    }
                    .onDelete { indices in
                        meeting.todoItems.remove(atOffsets: indices)
                    }
                }
            }
            
            HStack {
                Button("添加待办事项") {
                    meeting.todoItems.append(TodoItem(content: ""))
                }
                Spacer()
            }
            .padding()
        }
    }
    
    private var previewTab: some View {
        ScrollView {
            Text(appState.generateMarkdown(for: meeting))
                .font(.system(.body, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
    }
}

struct TodoItemRow: View {
    @Binding var todo: TodoItem
    @State private var showingDetail = false
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: {
                todo.isCompleted.toggle()
            }) {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(todo.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)
            
            TextField("待办内容", text: $todo.content)
                .strikethrough(todo.isCompleted)
            
            Spacer()
            
            if let assignee = todo.assignee {
                Text("@\(assignee)")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
            
            if let deadline = todo.deadline {
                Text(deadline.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Button(action: {
                showingDetail = true
            }) {
                Image(systemName: "info.circle")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showingDetail) {
            TodoDetailSheet(todo: $todo)
        }
    }
}

struct TodoDetailSheet: View {
    @Binding var todo: TodoItem
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 20) {
            Text("编辑待办事项")
                .font(.headline)
            
            Form {
                TextField("内容", text: $todo.content)
                
                TextField("负责人", text: Binding(
                    get: { todo.assignee ?? "" },
                    set: { todo.assignee = $0.isEmpty ? nil : $0 }
                ))
                
                DatePicker("截止日期", selection: Binding(
                    get: { todo.deadline ?? Date() },
                    set: { todo.deadline = $0 }
                ), displayedComponents: .date)
                .disabled(todo.deadline == nil)
                
                Toggle("设置截止日期", isOn: Binding(
                    get: { todo.deadline != nil },
                    set: { todo.deadline = $0 ? Date() : nil }
                ))
            }
            .formStyle(.grouped)
            
            Button("完成") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(width: 400, height: 350)
    }
}
