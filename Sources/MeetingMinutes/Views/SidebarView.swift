import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var appState: AppState
    @Binding var searchText: String
    
    var filteredMeetings: [Meeting] {
        if searchText.isEmpty {
            if let project = appState.selectedProject {
                return appState.meetings.filter { $0.projectID == project.id }
            }
            return appState.meetings
        } else {
            return appState.meetings.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.transcript.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        List(selection: $appState.selectedMeeting) {
            Section("项目") {
                ForEach(appState.projects) { project in
                    ProjectRow(project: project)
                        .tag(project as Project?)
                        .contextMenu {
                            Button("删除项目", role: .destructive) {
                                appState.deleteProject(project)
                            }
                        }
                }
                
                Button(action: {
                    appState.showingNewProject = true
                }) {
                    Label("新建项目", systemImage: "plus.circle")
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            
            Section("会议纪要") {
                if filteredMeetings.isEmpty {
                    Text("暂无会议记录")
                        .foregroundColor(.secondary)
                        .italic()
                } else {
                    ForEach(filteredMeetings) { meeting in
                        MeetingRow(meeting: meeting)
                            .tag(meeting as Meeting?)
                            .contextMenu {
                                Button("删除会议", role: .destructive) {
                                    appState.deleteMeeting(meeting)
                                }
                            }
                    }
                }
                
                Button(action: {
                    appState.createNewMeeting()
                }) {
                    Label("新建会议", systemImage: "plus.circle")
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("会议纪要")
        .toolbar {
            ToolbarItemGroup {
                Button(action: {
                    appState.createNewMeeting()
                }) {
                    Image(systemName: "square.and.pencil")
                }
            }
        }
    }
}

struct ProjectRow: View {
    @EnvironmentObject var appState: AppState
    let project: Project
    
    var meetingCount: Int {
        appState.meetings.filter { $0.projectID == project.id }.count
    }
    
    var isSelected: Bool {
        appState.selectedProject?.id == project.id
    }
    
    var body: some View {
        HStack {
            Image(systemName: "folder.fill")
                .foregroundColor(.blue)
            VStack(alignment: .leading) {
                Text(project.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text("\(meetingCount) 个会议")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            appState.selectedProject = isSelected ? nil : project
        }
        .listRowBackground(isSelected ? Color.accentColor.opacity(0.2) : nil)
    }
}

struct MeetingRow: View {
    let meeting: Meeting
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(meeting.title)
                .font(.subheadline)
                .fontWeight(.medium)
                .lineLimit(1)
            
            HStack {
                Text(meeting.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if meeting.audioURL != nil {
                    Image(systemName: "waveform")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                if !meeting.transcript.isEmpty {
                    Image(systemName: "doc.text")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
