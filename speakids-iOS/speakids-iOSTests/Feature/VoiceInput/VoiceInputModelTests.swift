//
//  VoiceInputModelTests.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/28/26.
//

import Testing

@testable import speakids_iOS

struct VoiceInputModelTests {
    @Test
    func returnsZeroWhenThereAreNoSamples() {
        #expect(VoiceInputModel.audioLevel(of: [Float]()) == 0)
    }

    @Test
    func returnsZeroForSilence() {
        #expect(VoiceInputModel.audioLevel(of: [Float](repeating: 0, count: Sample.count)) == 0)
    }

    @Test
    func returnsZeroBelowMinimumDecibel() {
        let samples = [Float](repeating: Sample.quietAmplitude, count: Sample.count)

        #expect(VoiceInputModel.audioLevel(of: samples) == 0)
    }

    @Test
    func returnsOneAboveMaximumDecibel() {
        let samples = [Float](repeating: Sample.loudAmplitude, count: Sample.count)

        #expect(VoiceInputModel.audioLevel(of: samples) == 1)
    }

    @Test
    func returnsHalfAtMiddleDecibel() {
        let samples = [Float](repeating: Sample.middleAmplitude, count: Sample.count)

        #expect(abs(VoiceInputModel.audioLevel(of: samples) - 0.5) < Sample.tolerance)
    }

    @Test
    func ignoresSignOfSamples() {
        let samples = [Sample.middleAmplitude, -Sample.middleAmplitude]

        #expect(abs(VoiceInputModel.audioLevel(of: samples) - 0.5) < Sample.tolerance)
    }
}

private enum Sample {
    static let count = 1_024
    static let quietAmplitude: Float = 0.001
    static let middleAmplitude: Float = 0.017783
    static let loudAmplitude: Float = 1
    static let tolerance: Float = 0.001
}
