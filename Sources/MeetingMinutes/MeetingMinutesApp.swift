import SwiftUI

@main
struct MeetingMinutesApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("新建会议纪要") {
                    appState.createNewMeeting()
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandMenu("项目") {
                Button("新建项目") {
                    appState.showingNewProject = true
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])
            }
        }
    }
}
