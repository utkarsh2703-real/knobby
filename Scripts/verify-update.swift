// Verifies an update archive's signature against KnobbyUpdateKey in Info.plist.
// Compiled alongside Sources/KnobbyCore/Update.swift so it uses the same check as the app.
// Usage: swiftc -parse-as-library Sources/KnobbyCore/Update.swift Scripts/verify-update.swift -o verify-update
//        ./verify-update <zip> <sig> <Info.plist>
import Foundation

@main
enum VerifyUpdate {
    static func main() {
        let arguments = CommandLine.arguments
        guard arguments.count == 4 else {
            fail("usage: verify-update <zip> <sig> <Info.plist>")
        }
        guard let plist = NSDictionary(contentsOfFile: arguments[3]),
              let publicKey = plist["KnobbyUpdateKey"] as? String,
              !publicKey.isEmpty
        else {
            fail("KnobbyUpdateKey is missing from \(arguments[3]).")
        }
        let archive: Data
        let signature: Data
        do {
            archive = try Data(contentsOf: URL(filePath: arguments[1]))
            signature = try Data(contentsOf: URL(filePath: arguments[2]))
        } catch {
            fail("Couldn't read update files: \(error.localizedDescription)")
        }
        guard UpdateSignature.isValid(signature, for: archive, publicKey: publicKey) else {
            fail("Signature verification failed for \(arguments[1]).")
        }
        print("Verified \(arguments[1])")
    }

    private static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(1)
    }
}
