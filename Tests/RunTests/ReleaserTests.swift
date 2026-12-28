@testable import Run
import Versioning
import XCTest

final class ReleaserTests: XCTestCase {
    func testReleaseWhenNoPreviousRelease() async throws {
        let session = MockAPISession()
        
        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha)
        
        XCTAssertEqual(session.didCallCompare?.0, "HEAD^")
        XCTAssertEqual(session.didCallCompare?.1, sha)
        
        XCTAssertEqual(session.didCallCreateReference?.0, "0.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "0.2.1")
        
        XCTAssertEqual(version, Version(0, 2, 1))
    }
    
    func testReleaseWhenRelease() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true
        
        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha)
        
        XCTAssertEqual(session.didCallCompare?.0, "1.0.0")
        XCTAssertEqual(session.didCallCompare?.1, sha)
        
        XCTAssertEqual(session.didCallCreateReference?.0, "1.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "1.2.1")
        
        XCTAssertEqual(version, Version(1, 2, 1))
    }

    func testReleaseWhenTagOnly() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true

        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha, tagOnly: true)

        XCTAssertEqual(session.didCallCompare?.0, "1.0.0")
        XCTAssertEqual(session.didCallCompare?.1, sha)

        XCTAssertEqual(session.didCallCreateReference?.0, "1.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertNil(session.didCallCreateRelease)

        XCTAssertEqual(version, Version(1, 2, 1))
    }

    func testReleaseOfSquashedCommits() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true
        session.useMultiCommit = true
        
        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha)
        
        XCTAssertEqual(session.didCallCompare?.0, "1.0.0")
        XCTAssertEqual(session.didCallCompare?.1, sha)
        
        XCTAssertEqual(session.didCallCreateReference?.0, "1.3.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "1.3.1")
        
        XCTAssertEqual(version, Version(1, 3, 1))
    }

    func testVPrefixWhenNoPreviousRelease() async throws {
        let session = MockAPISession()

        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha, vPrefix: true)

        XCTAssertEqual(session.didCallCompare?.0, "HEAD^")
        XCTAssertEqual(session.didCallCreateReference?.0, "v0.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "v0.2.1")

        XCTAssertEqual(version, Version(0, 2, 1))
    }

    func testVPrefixWhenPreviousTagHasNoPrefix() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true

        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha, vPrefix: true)

        XCTAssertEqual(session.didCallCompare?.0, "1.0.0")
        XCTAssertEqual(session.didCallCreateReference?.0, "v1.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "v1.2.1")

        XCTAssertEqual(version, Version(1, 2, 1))
    }

    func testVPrefixWhenPreviousTagHasPrefix() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true
        session.latestTag = "v1.0.0"

        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha, vPrefix: true)

        XCTAssertEqual(session.didCallCompare?.0, "v1.0.0")
        XCTAssertEqual(session.didCallCreateReference?.0, "v1.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "v1.2.1")

        XCTAssertEqual(version, Version(1, 2, 1))
    }

    func testVPrefixWhenTagOnly() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true
        session.latestTag = "v1.0.0"

        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha, tagOnly: true, vPrefix: true)

        XCTAssertEqual(session.didCallCompare?.0, "v1.0.0")
        XCTAssertEqual(session.didCallCreateReference?.0, "v1.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertNil(session.didCallCreateRelease)

        XCTAssertEqual(version, Version(1, 2, 1))
    }

    func testNoVPrefixWhenPreviousTagHasPrefix() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true
        session.latestTag = "v1.0.0"

        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha)

        XCTAssertEqual(session.didCallCompare?.0, "v1.0.0")
        XCTAssertEqual(session.didCallCreateReference?.0, "1.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "1.2.1")

        XCTAssertEqual(version, Version(1, 2, 1))
    }

    func testUnrecognisedPreviousTagIsTreatedAsZero() async throws {
        let session = MockAPISession()
        session.previousReleaseExists = true
        session.latestTag = "nightly"

        let sha = UUID().uuidString
        let sut = Releaser(session: session)
        let version = try await sut.makeRelease(sha: sha)

        XCTAssertEqual(session.didCallCompare?.0, "0.0.0")
        XCTAssertEqual(session.didCallCreateReference?.0, "0.2.1")
        XCTAssertEqual(session.didCallCreateReference?.1, sha)
        XCTAssertEqual(session.didCallCreateRelease, "0.2.1")

        XCTAssertEqual(version, Version(0, 2, 1))
    }
}
