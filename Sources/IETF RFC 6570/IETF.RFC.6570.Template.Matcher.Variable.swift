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
        var index = 0
        while index < text.count {
            guard text[index] == UInt8(ascii: "%") else {
                result.append(text[index])
                index += 1
                continue
            }
            let scalar = encodedScalar(text[index...])
            result.append(contentsOf: scalar ?? Array(text[index..<(index + 3)]))
            index += 3 * (scalar?.count ?? 1)
        }
        return result
    }

    private static func encodedScalar(_ text: ArraySlice<UInt8>) -> [UInt8]? {
        let lead = IETF.RFC.`3986`.percentDecode(text.prefix(3))[0]
        guard !IETF.RFC.`3986`.ByteSet.unreserved.union(.reserved).contains(lead) else { return nil }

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
