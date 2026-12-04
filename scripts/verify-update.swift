import Foundation
import CryptoKit

guard CommandLine.arguments.count == 4,
      let signature = Data(base64Encoded: CommandLine.arguments[2]),
      let publicKey = Data(base64Encoded: CommandLine.arguments[3]) else {
    fputs("Usage: verify-update archive signature public-key\n", stderr)
    exit(2)
}
let key = try Curve25519.Signing.PublicKey(rawRepresentation: publicKey)
let archive = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
guard key.isValidSignature(signature, for: archive) else {
    fputs("Update signature does not match the app's embedded public key\n", stderr)
    exit(1)
}
print("Archive verified against the app's embedded public key")
