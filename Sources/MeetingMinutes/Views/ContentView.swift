import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var searchText = ""
    
    var body: some View {
        NavigationSplitView {
            SidebarView(searchText: $searchText)
                .navigationSplitViewColumnWidth(min: 250, ideal: 280)
        } detail: {
            DetailView()
        }
        .sheet(isPresented: $appState.showingNewProject) {
            NewProjectSheet()
        }
        .sheet(isPresented: $appState.showingAudioImporter) {
            if let meeting = appState.selectedMeeting {
                AudioImportSheet(meeting: meeting)
            }
        }
        .searchable(text: $searchText, prompt: "搜索会议或项目")
    }
}
