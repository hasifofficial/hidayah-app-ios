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
            apiClientService: APIClientService(session: StubURLProtocol.makeSession()),
            appVersion: "2.3",
            osVersion: "17.4.1",
            deviceID: "6f1c2a9e-0b7d-4c1e-9a52-3e8d7f4b1c20"
        )
    }

    override func tearDown() {
        StubURLProtocol.reset()
        sut = nil
        super.tearDown()
    }

    func test_getFeatureFlags_should_requestPortal_withPlatformAndVersions_withoutHTTPCache() async throws {
        // Arrange
        StubURLProtocol.respond(json: """
        {"flags":[{"key":"isQuranEnabled","type":"bool","value":true}]}
        """)

        // Act
        let response = try await sut.getFeatureFlags()

        // Assert
        let request = StubURLProtocol.requests.first
        #if DEBUG
        let clientID = "hx_yf9k4jahyw"
        #else
        let clientID = "hx_dvqq9qetqn"
        #endif
        XCTAssertEqual(
            request?.url?.absoluteString,
            "https://experiments.hasifofficial.com/api/v1/clients/\(clientID)/flags?platform=ios&app_version=2.3&os_version=17.4.1&device_id=6f1c2a9e-0b7d-4c1e-9a52-3e8d7f4b1c20"
        )
        XCTAssertEqual(request?.httpMethod, "GET")
        XCTAssertEqual(request?.cachePolicy, .reloadIgnoringLocalCacheData)
        XCTAssertEqual(request?.timeoutInterval, 10)
        XCTAssertEqual(response.flags, [.init(key: "isQuranEnabled", type: "bool", value: .bool(true))])
    }

    func test_getFeatureFlags_should_leaveOutVersions_the_portal_would_reject() async throws {
        // Arrange
        sut = FeatureService(
            apiClientService: APIClientService(session: StubURLProtocol.makeSession()),
            appVersion: "2.3-beta",
            osVersion: "17.4"
        )
        StubURLProtocol.respond(json: #"{"flags":[]}"#)

        // Act
        _ = try await sut.getFeatureFlags()

        // Assert
        XCTAssertEqual(StubURLProtocol.requests.first?.url?.query, "platform=ios&os_version=17.4")
    }

    func test_getFeatureFlags_should_ignoreFieldsItDoesNotKnow() async throws {
        // Arrange: the old static file's extra fields
        StubURLProtocol.respond(json: """
        {"schemaVersion":1,"updatedAt":"2026-11-28T00:00:00Z","flags":[{"key":"isQuranEnabled","type":"bool","value":true}]}
        """)

        // Act
        let response = try await sut.getFeatureFlags()

        // Assert
        XCTAssertEqual(response.flags, [.init(key: "isQuranEnabled", type: "bool", value: .bool(true))])
    }

    func test_isSendableVersion() {
        XCTAssertTrue(ExperimentsPortal.isSendableVersion("2.3"))
        XCTAssertTrue(ExperimentsPortal.isSendableVersion("17.4.1"))
        XCTAssertTrue(ExperimentsPortal.isSendableVersion("26"))
        XCTAssertFalse(ExperimentsPortal.isSendableVersion("2.3-beta"))
        XCTAssertFalse(ExperimentsPortal.isSendableVersion(""))
        XCTAssertFalse(ExperimentsPortal.isSendableVersion("1.2.3.4.5"))
    }

    func test_getFeatureFlags_should_readOptionalFields() async throws {
        // Arrange
        StubURLProtocol.respond(json: """
        {"flags":[{"key":"isQadaFastingEnabled","type":"bool","value":true,"minVersion":{"ios":"2.1"},"platforms":{"android":{"value":false}}}]}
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
