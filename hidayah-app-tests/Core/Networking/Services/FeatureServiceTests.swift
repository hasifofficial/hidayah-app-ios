//
//  FeatureServiceTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class FeatureServiceTests: XCTestCase {
    private var sut: FeatureService!

    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
        sut = FeatureService(
            apiClientService: APIClientService(session: StubURLProtocol.makeSession())
        )
    }

    override func tearDown() {
        StubURLProtocol.reset()
        sut = nil
        super.tearDown()
    }

    func test_getFeatureFlags_should_requestConfigFile_withoutHTTPCache() async throws {
        // Arrange
        StubURLProtocol.respond(json: """
        {"schemaVersion":1,"updatedAt":"2026-11-28T00:00:00Z","flags":[{"key":"isQuranEnabled","type":"bool","value":true}]}
        """)

        // Act
        let response = try await sut.getFeatureFlags()

        // Assert
        let request = StubURLProtocol.requests.first
        #if DEBUG
        let expectedURL = "https://hidayah.hasifofficial.com/experiments/staging/config.json"
        #else
        let expectedURL = "https://hidayah.hasifofficial.com/experiments/config.json"
        #endif
        XCTAssertEqual(request?.url?.absoluteString, expectedURL)
        XCTAssertEqual(request?.httpMethod, "GET")
        XCTAssertEqual(request?.cachePolicy, .reloadIgnoringLocalCacheData)
        XCTAssertEqual(request?.timeoutInterval, 10)
        XCTAssertEqual(response.schemaVersion, 1)
        XCTAssertEqual(response.flags, [.init(key: "isQuranEnabled", type: "bool", value: .bool(true))])
    }

    func test_getFeatureFlags_should_readOptionalFields() async throws {
        // Arrange
        StubURLProtocol.respond(json: """
        {"schemaVersion":1,"flags":[{"key":"isQadaFastingEnabled","type":"bool","value":true,"minVersion":{"ios":"2.1"},"platforms":{"android":{"value":false}}}]}
        """)

        // Act
        let flag = try await sut.getFeatureFlags().flags.first

        // Assert
        XCTAssertEqual(flag?.minVersion, ["ios": "2.1"])
        XCTAssertEqual(flag?.platforms, ["android": .init(value: .bool(false))])
    }

    func test_getFeatureFlags_should_throw_when_responseIsNotTheFile() async {
        // Arrange
        StubURLProtocol.respond(json: "<html>Not found</html>")

        // Act & Assert
        do {
            _ = try await sut.getFeatureFlags()
            XCTFail("Expected an error")
        } catch {}
    }
}
