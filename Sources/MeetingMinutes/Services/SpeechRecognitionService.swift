import Foundation
import Speech
import AVFoundation

actor SpeechRecognitionService {
    private let speechRecognizer: SFSpeechRecognizer?
    
    init() {
        self.speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh_CN"))
    }
    
    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }
    
    func transcribeAudio(url: URL, progressHandler: @escaping (Double) -> Void) async throws -> String {
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            throw SpeechError.notAvailable
        }
        
        let authorized = await requestAuthorization()
        guard authorized else {
            throw SpeechError.notAuthorized
        }
        
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = true
        
        return try await withCheckedThrowingContinuation { continuation in
            var lastTranscript = ""
            let duration = self.getAudioDuration(url: url)
            
            recognizer.recognitionTask(with: request) { result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                if let result = result {
                    lastTranscript = result.bestTranscription.formattedString
                    let progress = (result.bestTranscription.segments.last?.timestamp ?? 0) / max(1, duration)
                    progressHandler(min(progress, 1.0))
                    
                    if result.isFinal {
                        continuation.resume(returning: lastTranscript)
                    }
                }
            }
        }
    }
    
    nonisolated func getAudioDuration(url: URL) -> TimeInterval {
        let asset = AVURLAsset(url: url)
        return CMTimeGetSeconds(asset.duration)
    }
}

enum SpeechError: Error {
    case notAvailable
    case notAuthorized
}
