import Foundation
import XCTest
@testable import HEX

/// A sideloaded Hex (SideStore, AltStore) finds the App Group its signer renamed.
final class AppGroupResolverTests: XCTestCase {
    private let base = "group.anomaly.hex.mobile"

    /// A provisioning profile as a signer embeds it: binary CMS bytes around the property list.
    private func profile(groups: [String]?) throws -> Data {
        var entitlements: [String: Any] = ["application-identifier": "ABCDE12345.anomaly.hex.mobile.ABCDE12345"]
        if let groups { entitlements["com.apple.security.application-groups"] = groups }
        let plist = try PropertyListSerialization.data(
            fromPropertyList: ["Name": "SideStore", "Entitlements": entitlements], format: .xml, options: 0
        )
        return Data([0x30, 0x82, 0x3C, 0x00, 0x06, 0x09]) + plist + Data([0xA0, 0x82, 0x0D, 0x3C])
    }

    func testReadsTheGroupsAProvisioningProfileGrants() throws {
        let renamed = base + ".ABCDE12345"
        XCTAssertEqual(AppGroupResolver.groups(inProfile: try profile(groups: [renamed])), [renamed])
        XCTAssertEqual(AppGroupResolver.groups(inProfile: try profile(groups: nil)), [])
        XCTAssertEqual(AppGroupResolver.groups(inProfile: Data("not a profile".utf8)), [])
        XCTAssertEqual(AppGroupResolver.groups(inProfile: Data()), [])
    }

    /// Hex's own group renamed SideStore's way comes first; any other group the profile grants
    /// (a signer naming it its own way) follows, in the profile's order.
    func testCandidatesPreferTheBaseGroupRenamed() {
        let granted = [
            "group.ABCDE12345.hex",
            base + "extra.ABCDE12345",
            base + ".ABCDE12345",
            base,
        ]
        XCTAssertEqual(
            AppGroupResolver.candidates(base: base, granted: granted),
            [base + ".ABCDE12345", "group.ABCDE12345.hex", base + "extra.ABCDE12345"]
        )
        XCTAssertEqual(AppGroupResolver.candidates(base: base, granted: []), [])
    }

    /// With no profile in the bundle (an App Store build, or the test host) and no usable group,
    /// the name stays the one Hex is published with.
    func testFallsBackToTheBaseGroup() {
        XCTAssertEqual(AppGroupResolver.provisionedGroups(in: Bundle(for: Self.self)), [])
        XCTAssertEqual(AppGroupResolver.resolve(base: "group.example.not-entitled", bundle: Bundle(for: Self.self)), "group.example.not-entitled")
    }
}
