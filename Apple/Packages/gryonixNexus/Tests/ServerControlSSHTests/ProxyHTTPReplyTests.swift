import XCTest
@testable import ServerControlSSH

final class ProxyHTTPReplyTests: XCTestCase {
    func testTheReplyIsMeasuredInBytesNotCharacters() throws {
        let reply = Array("HTTP/1.1 200 Connection established\r\n\r\n".utf8)
        let banner = Array("SSH-2.0-OpenSSH_10.0\r\n".utf8) + [0x00, 0x00, 0x04, 0xFF, 0xC3]
        let read = try XCTUnwrap(ProxyHandshakeHandler.httpReply(reply + banner))
        XCTAssertEqual(read.code, 200)
        XCTAssertEqual(read.status, "HTTP/1.1 200 Connection established")
        XCTAssertEqual(read.length, reply.count)
        XCTAssertEqual(Array((reply + banner)[read.length...]), banner)
    }

    func testHeadersAreSkippedWithTheStatusLine() throws {
        let reply = Array("HTTP/1.0 200 OK\r\nProxy-Agent: lab\r\nVia: 1.1 x\r\n\r\n".utf8)
        let read = try XCTUnwrap(ProxyHandshakeHandler.httpReply(reply + [0x53]))
        XCTAssertEqual(read.length, reply.count)
    }

    func testARefusalCarriesItsCode() throws {
        let read = try XCTUnwrap(ProxyHandshakeHandler.httpReply(Array("HTTP/1.1 407 Proxy Authentication Required\r\n\r\n".utf8)))
        XCTAssertEqual(read.code, 407)
    }

    func testAnUnfinishedReplyWaitsForMore() {
        XCTAssertNil(ProxyHandshakeHandler.httpReply(Array("HTTP/1.1 200 Connection established\r\n".utf8)))
        XCTAssertNil(ProxyHandshakeHandler.httpReply([]))
    }
}
