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
