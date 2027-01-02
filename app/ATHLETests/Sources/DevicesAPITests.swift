import XCTest

/// The app's half of the signed-in devices contract (docs/technical-excellence/DEVICES.md). The server's half runs against
/// a real database in backend/test-db/devices.test.js.
final class DevicesAPITests: XCTestCase {
    override func tearDown() {
        StubURLProtocol.handler = nil
        super.tearDown()
    }

    private let client = APIClient(baseURL: URL(string: "https://example.invalid/athle")!, session: StubURLProtocol.makeSession())

    private func answer(_ status: Int, _ json: String = "") {
        StubURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, Data(json.utf8))
        }
    }

    func testTheListIsReadWithDatesAndAnUnknownKindStaysInIt() async throws {
        answer(200, """
        {"devices": [
          {"id": "a", "kind": "app", "device": "iPhone", "signedInAt": "2027-01-02T10:00:00.000Z", "lastUsedOn": "2027-01-03", "current": true},
          {"id": "b", "kind": "dashboard", "device": "Safari on Mac", "signedInAt": "2027-01-01T10:00:00.000Z", "lastUsedOn": null, "current": false},
          {"id": "c", "kind": "watch", "device": "Watch", "signedInAt": "2027-01-01T10:00:00.000Z", "lastUsedOn": "2027-01-03T08:00:00.000Z", "current": false}
        ], "olderSignIns": true}
        """)
        let list = try await client.signedInDevices(sessionToken: "t")
        XCTAssertTrue(list.olderSignIns)
        XCTAssertEqual(list.devices.map(\.id), ["a", "b", "c"])
        XCTAssertEqual(list.devices.map(\.current), [true, false, false])
        XCTAssertEqual(list.devices[0].kind, .app)
        XCTAssertEqual(list.devices[1].kind, .browser)
        XCTAssertNil(list.devices[2].kind)
        XCTAssertNotNil(list.devices[0].lastUsedOn)
        XCTAssertNil(list.devices[1].lastUsedOn)
        XCTAssertNotNil(list.devices[2].lastUsedOn)
    }

    func testLoggingOutADeviceThatIsAlreadyGoneIsDone() async throws {
        answer(404, #"{"error": "not_found"}"#)
        try await client.signOutDevice(id: "x", sessionToken: "t")
        answer(204)
        try await client.signOutThisDevice(sessionToken: "t")
    }

    func testLoggingOutWithoutAConnectionSaysSo() async {
        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        do {
            try await client.signOutDevice(id: "x", sessionToken: "t")
            XCTFail("the athlete would believe the lost phone is logged out")
        } catch {
            XCTAssertNil(SessionEnd(error), "no connection never counts as logged out")
        }
    }

    func testLogOutAllOthersKeepsTheNewTokenOnlyWhenThereIsOne() async throws {
        let store = InMemoryTokenStore(token: "mine")
        answer(200, #"{"signedOut": 2}"#)
        var ended = try await DeviceSessions.signOutOthers(apiClient: client, tokenStore: store)
        XCTAssertEqual(ended, 2)
        XCTAssertEqual(try store.read(), "mine")
        answer(200, #"{"signedOut": 1, "sessionToken": "new"}"#)
        ended = try await DeviceSessions.signOutOthers(apiClient: client, tokenStore: store)
        XCTAssertEqual(ended, 1)
        XCTAssertEqual(try store.read(), "new")
    }

    func testLogOutAllOthersNeverReplacesSomeoneElsesSignIn() async throws {
        let store = InMemoryTokenStore(token: "mine")
        StubURLProtocol.handler = { request in
            try store.save("the next athlete's") // signed in while the answer was on its way
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                    Data(#"{"signedOut": 1, "sessionToken": "new"}"#.utf8))
        }
        _ = try await DeviceSessions.signOutOthers(apiClient: client, tokenStore: store)
        XCTAssertEqual(try store.read(), "the next athlete's")
    }

    func testOnlyAClearAnswerEndsTheSession() {
        func http(_ status: Int, _ code: String?) -> Error { APIClient.APIError.http(status: status, code: code) }
        XCTAssertEqual(SessionEnd(http(401, "signed_out")), .signedOut)
        XCTAssertEqual(SessionEnd(http(401, "account_gone")), .accountGone)
        XCTAssertEqual(SessionEnd(http(401, "expired")), .expired)
        for other in [http(401, nil), http(401, "missing_authorization"), http(403, "signed_out"), http(451, "parent_consent_needed"),
                      http(500, nil), APIClient.APIError.transport(underlying: URLError(.timedOut))] {
            XCTAssertNil(SessionEnd(other), "\(other)")
        }
    }

    func testAnAnswerToAnOlderTokenSaysNothingAboutTheNewOne() {
        let error = APIClient.APIError.http(status: 401, code: "signed_out")
        let store = InMemoryTokenStore(token: "new")
        XCTAssertNil(DeviceSessions.ended(error, sentWith: "old", tokenStore: store))
        XCTAssertEqual(DeviceSessions.ended(error, sentWith: "new", tokenStore: store), .signedOut)
    }

    func testThePhoneNamesItsKindAndNothingElse() {
        XCTAssertEqual(DeviceSessions.word(forMachine: "iPhone17,3"), "iPhone")
        XCTAssertEqual(DeviceSessions.word(forMachine: "iPad16,1"), "iPad")
        XCTAssertEqual(DeviceSessions.word(forMachine: "arm64"), "iPhone")
        XCTAssertTrue(["iPhone", "iPad"].contains(DeviceSessions.deviceWord))
    }

    func testLoggingOthersOutIsPossibleWhileAParentsOKIsMissing() {
        XCTAssertTrue(ParentConsent.allows(method: "POST", path: "/athle/athlete/devices/sign-out-others", serverAllowed: false))
        XCTAssertFalse(ParentConsent.allows(method: "PUT", path: "/athle/push/device", serverAllowed: false))
    }
}
