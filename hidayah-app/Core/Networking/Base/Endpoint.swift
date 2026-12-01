//
//  Endpoint.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation

protocol Endpoint {
    var scheme: String { get }
    var host: String { get }
    var path: String { get }
    var queryItems: [URLQueryItem]? { get }
    var method: RequestMethod { get }
    var header: [String: String]? { get }
    var body: [String: String]? { get }
    /// Sent as a web form in place of `body`.
    var formItems: [URLQueryItem]? { get }
    var cachePolicy: URLRequest.CachePolicy { get }
    var timeoutInterval: TimeInterval { get }
}

extension Endpoint {
    var scheme: String {
        return "https"
    }

    var host: String {
        return "api.alquran.cloud"
    }

    var queryItems: [URLQueryItem]? {
        return nil
    }

    var formItems: [URLQueryItem]? {
        return nil
    }

    var cachePolicy: URLRequest.CachePolicy {
        return .useProtocolCachePolicy
    }

    var timeoutInterval: TimeInterval {
        return 60
    }
}
