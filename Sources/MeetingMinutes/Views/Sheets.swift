import SwiftUI
import UniformTypeIdentifiers
import AVFoundation

struct NewProjectSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var projectName = ""
    @State private var projectDescription = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("新建项目")
                .font(.headline)
            
            Form {
                TextField("项目名称", text: $projectName)
                TextField("项目描述", text: $projectDescription, axis: .vertical)
                    .frame(height: 80)
            }
            .formStyle(.grouped)
            
            HStack {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                
                Button("创建") {
                    appState.addProject(name: projectName, description: projectDescription)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(projectName.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
        .frame(width: 400)
    }
}

struct AudioImportSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let meeting: Meeting
    @State private var isImporting = false
    @State private var audioPlayer: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var currentTime: TimeInterval = 0
    @State private var duration: TimeInterval = 0
    @State private var selectedURL: URL?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("导入录音")
                .font(.headline)
            
            if let url = selectedURL {
                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: "waveform")
                            .foregroundColor(.blue)
                        Text(url.lastPathComponent)
                            .font(.caption)
                        Spacer()
                    }
                    
                    HStack(spacing: 12) {
                        Button(action: togglePlayback) {
                            Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                .font(.system(size: 32))
                        }
                        .buttonStyle(.plain)
                        
                        VStack(spacing: 4) {
                            Slider(value: $currentTime, in: 0...duration) { editing in
                                if !editing {
                                    audioPlayer?.currentTime = currentTime
                                }
                            }
                            
                            HStack {
                                Text(formatTime(currentTime))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(formatTime(duration))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .padding()
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(12)
            } else {
                Button(action: selectAudioFile) {
                    VStack(spacing: 12) {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 48))
                            .foregroundColor(.blue)
                        Text("点击选择音频文件")
                            .foregroundColor(.primary)
                        Text("支持 MP3, WAV, M4A 等格式")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }
            
            HStack {
                Button("取消") {
                    stopPlayback()
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                
                Button("导入") {
                    if let url = selectedURL {
                        appState.importAudio(url: url, for: meeting)
                    }
                    stopPlayback()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedURL == nil)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
        .frame(width: 450)
        .onDisappear {
            stopPlayback()
        }
    }
    
    private func selectAudioFile() {
        let openPanel = NSOpenPanel()
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.canChooseFiles = true
        openPanel.allowedContentTypes = [UTType.audio]
        
        if openPanel.runModal() == .OK, let url = openPanel.url {
            selectedURL = url
            setupAudioPlayer(with: url)
        }
    }
    
    private func setupAudioPlayer(with url: URL) {
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.prepareToPlay()
            duration = audioPlayer?.duration ?? 0
        } catch {
            print("无法播放音频: \(error)")
        }
    }
    
    private func togglePlayback() {
        if isPlaying {
            audioPlayer?.pause()
        } else {
            audioPlayer?.play()
            startProgressTimer()
        }
        isPlaying.toggle()
    }
    
    private func stopPlayback() {
        audioPlayer?.stop()
        isPlaying = false
    }
    
    private func startProgressTimer() {
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { timer in
            guard isPlaying, let player = audioPlayer else {
                timer.invalidate()
                return
            }
            currentTime = player.currentTime
            if currentTime >= duration {
                isPlaying = false
                timer.invalidate()
            }
        }
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

struct ExportSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let meeting: Meeting
    @State private var fileName = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("导出 Markdown")
                .font(.headline)
            
            Form {
                TextField("文件名", text: $fileName)
                Text("预览内容：")
                    .font(.caption)
                    .foregroundColor(.secondary)
                ScrollView {
                    Text(appState.generateMarkdown(for: meeting))
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 200)
                .border(Color.secondary.opacity(0.3))
            }
            .formStyle(.grouped)
            
            HStack {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                
                Button("导出") {
                    exportMarkdown()
                }
                .buttonStyle(.borderedProminent)
                .disabled(fileName.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
        .frame(width: 500, height: 450)
        .onAppear {
            fileName = meeting.title.replacingOccurrences(of: " ", with: "_")
        }
    }
    
    private func exportMarkdown() {
        let savePanel = NSSavePanel()
        let markdownType = UTType(filenameExtension: "md") ?? .plainText
        savePanel.allowedContentTypes = [markdownType, .plainText]
        savePanel.nameFieldStringValue = "\(fileName).md"
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            try? appState.exportMarkdown(for: meeting, to: url)
            dismiss()
        }
    }
}
