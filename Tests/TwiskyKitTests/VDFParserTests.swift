import XCTest
@testable import TwiskyKit

final class VDFParserTests: XCTestCase {
    func testParseSimpleKeyValue() {
        let input = #""key" "value""#
        let result = VDFParser.parse(input)
        XCTAssertNotNil(result)
        if case .string(let val) = result?["key"] {
            XCTAssertEqual(val, "value")
        } else {
            XCTFail("Expected string value")
        }
    }

    func testParseBlock() {
        let input = #"""
        "libraryfolders"
        {
            "1"
            {
                "path"    "/home/steam"
                "label"   ""
                "totalsize" "500000000000"
                "apps"
                {
                    "730"   "275998468"
                }
            }
        }
        """#
        let result = VDFParser.parse(input)
        XCTAssertNotNil(result)
        guard case .object(let libs) = result?["libraryfolders"] else {
            XCTFail("Expected object for libraryfolders"); return
        }
        guard case .object(let folder) = libs["1"] else {
            XCTFail("Expected object for folder 1"); return
        }
        guard case .string(let path) = folder["path"] else {
            XCTFail("Expected path string"); return
        }
        XCTAssertEqual(path, "/home/steam")
        guard case .object(let apps) = folder["apps"] else {
            XCTFail("Expected apps object"); return
        }
        guard case .string(let size) = apps["730"] else {
            XCTFail("Expected app size string"); return
        }
        XCTAssertEqual(size, "275998468")
    }

    func testParseMultipleKeys() {
        let input = #"""
        "AppState"
        {
            "appid" "730"
            "name"  "Counter-Strike 2"
            "installdir" "Counter-Strike Global Offensive"
            "SizeOnDisk" "275998468"
        }
        """#
        guard let manifest = VDFParser.parseManifest(input) else {
            XCTFail("Failed to parse manifest"); return
        }
        XCTAssertEqual(manifest["AppState.appid"], "730")
        XCTAssertEqual(manifest["AppState.name"], "Counter-Strike 2")
        XCTAssertEqual(manifest["AppState.installdir"], "Counter-Strike Global Offensive")
        XCTAssertEqual(manifest["AppState.SizeOnDisk"], "275998468")
    }

    func testParseComments() {
        let input = #"""
        // This is a comment
        "key" "value"
        // Another comment
        "nested"
        {
            // Comment inside block
            "sub" "val"
        }
        """#
        let result = VDFParser.parse(input)
        XCTAssertNotNil(result)
        guard case .string(let val) = result?["key"] else {
            XCTFail("Expected key"); return
        }
        XCTAssertEqual(val, "value")
        guard case .object(let nested) = result?["nested"] else {
            XCTFail("Expected nested object"); return
        }
        guard case .string(let sub) = nested["sub"] else {
            XCTFail("Expected sub value"); return
        }
        XCTAssertEqual(sub, "val")
    }

    func testParseEmptyString() {
        let result = VDFParser.parse("")
        XCTAssertNil(result)
    }

    func testParseBracketsOnly() {
        let result = VDFParser.parse("{}")
        XCTAssertNotNil(result)
        XCTAssertTrue(result?.isEmpty == true)
    }

    func testParseUnquotedKeys() {
        let input = #"simple_key "value""#
        let result = VDFParser.parse(input)
        XCTAssertNotNil(result)
        if case .string(let val) = result?["simple_key"] {
            XCTAssertEqual(val, "value")
        } else {
            XCTFail("Expected unquoted key to be parsed")
        }
    }

    func testManifestParsing() {
        let input = #"""
        "AppState"
        {
            "appid" "730"
            "name"  "Test Game"
            "installdir" "test"
            "SizeOnDisk" "1234567890"
        }
        """#
        let flat = VDFParser.parseManifest(input)
        XCTAssertEqual(flat?.count, 4)
        XCTAssertEqual(flat?["AppState.appid"], "730")
        XCTAssertEqual(flat?["AppState.name"], "Test Game")
        XCTAssertEqual(flat?["AppState.SizeOnDisk"], "1234567890")
    }

    func testSteamLibraryFolders() {
        let input = #"""
        "libraryfolders"
        {
            "0"
            {
                "path" "/mnt/games/SteamLibrary"
            }
            "1"
            {
                "path" "/ssd/steam"
            }
        }
        """#
        let result = VDFParser.parse(input)
        XCTAssertNotNil(result)
        guard case .object(let libs) = result?["libraryfolders"] else {
            XCTFail(); return
        }
        guard case .object(let f0) = libs["0"],
              case .string(let p0) = f0["path"] else {
            XCTFail(); return
        }
        XCTAssertEqual(p0, "/mnt/games/SteamLibrary")

        guard case .object(let f1) = libs["1"],
              case .string(let p1) = f1["path"] else {
            XCTFail(); return
        }
        XCTAssertEqual(p1, "/ssd/steam")
    }
}
