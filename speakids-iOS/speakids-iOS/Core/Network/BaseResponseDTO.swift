//
//  BaseResponseDTO.swift
//  speakids-iOS
//
//  Created by h2e on 11/19/26.
//

struct BaseResponseDTO<T: Decodable>: Decodable {
    let data: T?

    enum CodingKeys: String, CodingKey {
        case data = "result"
    }
}

struct ErrorResponseDTO: Decodable {
    let code: String
    let message: String
}

struct EmptyData: Decodable {}
