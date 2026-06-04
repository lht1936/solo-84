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
            
            recognizer.recognitionTask(with: request) { result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                if let result = result {
                    lastTranscript = result.bestTranscription.formattedString
                    progressHandler(result.bestTranscription.segments.last?.timestamp ?? 0 / max(1, self.getAudioDuration(url: url)))
                    
                    if result.isFinal {
                        continuation.resume(returning: lastTranscript)
                    }
                }
            }
        }
    }
    
    func getAudioDuration(url: URL) -> TimeInterval {
        let asset = AVURLAsset(url: url)
        return CMTimeGetSeconds(asset.duration)
    }
}

enum SpeechError: Error {
    case notAvailable
    case notAuthorized
}
