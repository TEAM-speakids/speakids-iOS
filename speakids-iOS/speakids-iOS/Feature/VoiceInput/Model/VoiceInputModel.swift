//
//  VoiceInputModel.swift
//  speakids-iOS
//
//  Created by dayeon on 11/22/26.
//

import Foundation

struct VoiceInputModel {
    let transcripts: AsyncStream<String>
    let audioLevels: AsyncStream<Float>
}

extension VoiceInputModel {
    nonisolated static func audioLevel(of samples: some Collection<Float>) -> Float {
        guard !samples.isEmpty else { return 0 }

        let sumOfSquares = samples.reduce(0) { $0 + $1 * $1 }
        let rms = (sumOfSquares / Float(samples.count)).squareRoot()
        let decibel = AudioLevel.decibelFactor * log10(max(rms, AudioLevel.minimumAmplitude))
        let range = AudioLevel.maximumDecibel - AudioLevel.minimumDecibel
        return min(max((decibel - AudioLevel.minimumDecibel) / range, 0), 1)
    }
}

private extension VoiceInputModel {
    enum AudioLevel {
        nonisolated static let decibelFactor: Float = 20
        nonisolated static let minimumDecibel: Float = -45
        nonisolated static let maximumDecibel: Float = -25
        nonisolated static let minimumAmplitude: Float = 1e-7
    }
}
