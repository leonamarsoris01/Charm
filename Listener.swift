import Foundation
import Speech
import AVFoundation

final class Listener {
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "es-MX"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var lastText = ""
    private var delivered = true
    private var active = false
    private var timeout: Timer?

    var onPartial: ((String) -> Void)?
    var onFinal: ((String) -> Void)?
    var onError: ((String) -> Void)?

    func requestPermissions(_ done: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            if status != .authorized {
                DispatchQueue.main.async { done(false) }
                return
            }
            AVAudioSession.sharedInstance().requestRecordPermission { ok in
                DispatchQueue.main.async { done(ok) }
            }
        }
    }

    func start() {
        guard let rec = recognizer, rec.isAvailable else {
            onError?("El reconocimiento de voz no está disponible. Revisa tu Wi-Fi.")
            return
        }
        delivered = false
        lastText = ""

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch {
            delivered = true
            onError?("No pude activar el micrófono.")
            return
        }

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        request = req

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            req.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            delivered = true
            onError?("No pude iniciar el micrófono.")
            return
        }
        active = true

        task = rec.recognitionTask(with: req) { [weak self] result, error in
            guard let self = self else { return }
            if let r = result {
                self.lastText = r.bestTranscription.formattedString
                DispatchQueue.main.async { self.onPartial?(self.lastText) }
                if r.isFinal { self.deliver() }
            }
            if error != nil { self.deliver() }
        }
    }

    func stop() {
        guard active else { return }
        active = false
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        timeout?.invalidate()
        timeout = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            self?.deliver()
        }
    }

    private func deliver() {
        DispatchQueue.main.async {
            if self.delivered { return }
            self.delivered = true
            self.timeout?.invalidate()
            self.task?.cancel()
            self.task = nil
            self.request = nil
            self.onFinal?(self.lastText)
        }
    }
}
