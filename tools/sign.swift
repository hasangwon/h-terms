// 업데이트 파일에 서명한다. 앱은 이 서명이 맞는 파일만 설치한다(Sparkle, Ed25519).
//   swift sign.swift new             새 비밀 키
//   swift sign.swift public          표준 입력의 비밀 키에 맞는 공개 키
//   swift sign.swift sign <파일>     표준 입력의 비밀 키로 만든 서명
import CryptoKit
import Foundation

func key() throws -> Curve25519.Signing.PrivateKey {
    guard let line = readLine(), let data = Data(base64Encoded: line) else {
        throw CocoaError(.coderInvalidValue)
    }
    return try Curve25519.Signing.PrivateKey(rawRepresentation: data)
}

switch CommandLine.arguments.dropFirst().first {
case "new":
    print(Curve25519.Signing.PrivateKey().rawRepresentation.base64EncodedString())
case "public":
    print(try key().publicKey.rawRepresentation.base64EncodedString())
case "sign":
    let file = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2]))
    print(try key().signature(for: file).base64EncodedString())
default:
    exit(64)
}
