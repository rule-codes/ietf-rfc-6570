import IETF_RFC_3986

extension IETF.RFC.`6570`.Template.Matcher {

    struct Variable: Hashable, Sendable {
        let name: String
        let allowReserved: Bool
        let isBare: Bool
    }
}

extension IETF.RFC.`6570`.Template.Matcher.Variable {

    func decode(_ text: [UInt8]) -> String? {
        String(
            validating: allowReserved ? Self.decodeReserved(text) : IETF.RFC.`3986`.percentDecode(text),
            as: UTF8.self
        )
    }

    private static func decodeReserved(_ text: [UInt8]) -> [UInt8] {
        var result: [UInt8] = []
        result.reserveCapacity(text.count)
        var rest = text[...]
        while let byte = rest.first {
            guard byte == UInt8(ascii: "%") else {
                result.append(byte)
                rest = rest.dropFirst()
                continue
            }
            if let scalar = encodedScalar(rest) {
                result.append(contentsOf: scalar)
                rest = rest.dropFirst(3 * scalar.count)
            } else {
                result.append(contentsOf: rest.prefix(3))
                rest = rest.dropFirst(3)
            }
        }
        return result
    }

    private static func encodedScalar(_ text: ArraySlice<UInt8>) -> [UInt8]? {
        guard let lead = IETF.RFC.`3986`.percentDecode(text.prefix(3)).first,
            !IETF.RFC.`3986`.ByteSet.unreserved.union(.reserved).contains(lead)
        else { return nil }

        if lead == UInt8(ascii: "%") {
            let following = text.dropFirst(3).prefix(2)
            let isTriplet = following.count == 2 && following.allSatisfy(IETF.RFC.`3986`.Grammar.isHexDigit)
            return isTriplet ? nil : [lead]
        }

        let count = max(1, (~lead).leadingZeroBitCount)
        let scalar = IETF.RFC.`3986`.percentDecode(text.prefix(3 * count))
        guard scalar.count == count, String(validating: scalar, as: UTF8.self) != nil else { return nil }
        return scalar
    }
}
