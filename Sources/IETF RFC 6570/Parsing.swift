import IETF_RFC_3986
import IETF_RFC_3987
import Index

extension IETF.RFC.`6570`.Template {

    internal static func parse(_ template: String) throws(IETF.RFC.`6570`.Error) -> [Component] {
        var components: [Component] = []
        try scan(template) { segment throws(IETF.RFC.`6570`.Error) in
            switch segment {
            case .component(let component):
                components.append(component)

            case .unexpanded(_, let error):
                throw error
            }
        }
        return components
    }

    internal static func scan<Failure: Swift::Error>(
        _ template: String,
        _ visit: (Segment) throws(Failure) -> Void
    ) throws(Failure) {
        let bytes = template.utf8
        var literalStart = bytes.startIndex
        var index = bytes.startIndex

        func closeLiteral() throws(Failure) {
            if literalStart < index {
                try visit(.component(.literal(String(template[literalStart..<index]))))
            }
        }

        while index < bytes.endIndex {
            if bytes[index] == UInt8(ascii: "{") {
                try closeLiteral()
                guard let closing = bytes[index...].firstIndex(of: UInt8(ascii: "}")) else {
                    let error = failure(.unclosedExpression, at: index, in: bytes)
                    try visit(.unexpanded(template[index...], error))
                    return
                }
                let end = bytes.index(after: closing)
                let segment: Segment
                do throws(IETF.RFC.`6570`.Error) {
                    let inner = bytes.index(after: index)..<closing
                    segment = .component(.expression(try parseExpression(bytes, in: inner)))
                } catch {
                    segment = .unexpanded(template[index..<end], error)
                }
                try visit(segment)
                index = end
                literalStart = end
            } else {
                do throws(IETF.RFC.`6570`.Error) {
                    index = try literalEnd(of: template, at: index)
                } catch {
                    try closeLiteral()
                    try visit(.unexpanded(template[index...], error))
                    return
                }
            }
        }

        try closeLiteral()
    }

    private static func scalar(of template: String, at index: String.Index) -> Unicode.Scalar {
        template.unicodeScalars[index]
    }

    private static func failure(
        _ reason: IETF.RFC.`6570`.Error.Reason,
        at index: String.Index,
        in bytes: String.UTF8View
    ) -> IETF.RFC.`6570`.Error {
        let offset = bytes.distance(from: bytes.startIndex, to: index)
        return IETF.RFC.`6570`.Error(reason, at: Index<UInt8>(Ordinal(UInt(offset))))
    }

    private static func literalEnd(
        of template: String,
        at index: String.Index
    ) throws(IETF.RFC.`6570`.Error) -> String.Index {
        let bytes = template.utf8
        let byte = bytes[index]
        if byte == UInt8(ascii: "%") {
            guard let end = percentEncodedEnd(bytes, at: index, before: bytes.endIndex) else {
                throw failure(.percentEncoding, at: index, in: bytes)
            }
            return end
        }
        switch byte {
        case 0x21, 0x23, 0x24, 0x26...0x3B, 0x3D, 0x3F...0x5B, 0x5D, 0x5F, 0x61...0x7A, 0x7E:
            return bytes.index(after: index)

        case 0x80...:
            let scalar = scalar(of: template, at: index)
            guard IETF.RFC.`3987`.Grammar.isUCSChar(scalar) || IETF.RFC.`3987`.Grammar.isIPrivate(scalar) else {
                throw failure(.literalCharacter, at: index, in: bytes)
            }
            return bytes.index(index, offsetBy: UTF8.width(scalar))

        default:
            throw failure(.literalCharacter, at: index, in: bytes)
        }
    }

    private static func percentEncodedEnd(
        _ bytes: String.UTF8View,
        at index: String.Index,
        before end: String.Index
    ) -> String.Index? {
        var position = bytes.index(after: index)
        for _ in 0..<2 {
            guard position < end, IETF.RFC.`3986`.Grammar.isHexDigit(bytes[position]) else { return nil }
            position = bytes.index(after: position)
        }
        return position
    }

    private static func isDigit(_ byte: UInt8) -> Bool {
        UInt8(ascii: "0") <= byte && byte <= UInt8(ascii: "9")
    }

    private static func parseExpression(
        _ bytes: String.UTF8View,
        in range: Range<String.Index>
    ) throws(IETF.RFC.`6570`.Error) -> Expression {
        var index = range.lowerBound
        var op = IETF.RFC.`6570`.Operator.simple

        if index < range.upperBound {
            let first = bytes[index]
            if let found = IETF.RFC.`6570`.Operator(rawValue: String(Character(Unicode.Scalar(first)))) {
                op = found
                index = bytes.index(after: index)
            } else {
                switch first {
                case UInt8(ascii: "="), UInt8(ascii: ","), UInt8(ascii: "!"), UInt8(ascii: "@"), UInt8(ascii: "|"): throw failure(.reservedOperator, at: index, in: bytes)
                default: break
                }
            }
        }

        var varspecs: [VarSpec] = []
        while true {
            varspecs.append(try parseVarSpec(bytes, from: &index, before: range.upperBound))
            guard index < range.upperBound else { return Expression(op: op, varspecs: varspecs) }
            index = bytes.index(after: index)
        }
    }

    private static func parseVarSpec(
        _ bytes: String.UTF8View,
        from index: inout String.Index,
        before end: String.Index
    ) throws(IETF.RFC.`6570`.Error) -> VarSpec {
        let start = index
        guard index < end, bytes[index] != UInt8(ascii: ","), bytes[index] != UInt8(ascii: ":"), bytes[index] != UInt8(ascii: "*") else {
            throw failure(.missingVariableName, at: index, in: bytes)
        }
        if bytes[index] == UInt8(ascii: ".") {
            throw failure(.variableNameDot, at: index, in: bytes)
        }

        while index < end {
            if bytes[index] == UInt8(ascii: ".") {
                let following = bytes.index(after: index)
                guard following < end, try variableCharacterEnd(bytes, at: following, before: end) != nil
                else {
                    throw failure(.variableNameDot, at: index, in: bytes)
                }
                index = following
            }
            guard let next = try variableCharacterEnd(bytes, at: index, before: end) else { break }
            index = next
        }

        let name = String(Substring(bytes[start..<index]))

        var modifier: IETF.RFC.`6570`.Modifier? = nil
        if index < end, bytes[index] == UInt8(ascii: "*") {
            modifier = .explode
            index = bytes.index(after: index)
        } else if index < end, bytes[index] == UInt8(ascii: ":") {
            index = bytes.index(after: index)
            modifier = .prefix(try parsePrefixLength(bytes, from: &index, before: end))
        }

        guard index == end || bytes[index] == UInt8(ascii: ",") else {
            let reason: IETF.RFC.`6570`.Error.Reason =
                modifier == nil ? .variableNameCharacter : .afterModifier
            throw failure(reason, at: index, in: bytes)
        }

        return VarSpec(name: name, modifier: modifier)
    }

    private static func variableCharacterEnd(
        _ bytes: String.UTF8View,
        at index: String.Index,
        before end: String.Index
    ) throws(IETF.RFC.`6570`.Error) -> String.Index? {
        let byte = bytes[index]
        if byte == UInt8(ascii: "%") {
            guard let next = percentEncodedEnd(bytes, at: index, before: end) else {
                throw failure(.percentEncoding, at: index, in: bytes)
            }
            return next
        }
        let isCharacter =
            byte < 0x80
            && (Character(Unicode.Scalar(byte)).ascii.isAlphanumeric || byte == UInt8(ascii: "_"))
        return isCharacter ? bytes.index(after: index) : nil
    }

    private static func parsePrefixLength(
        _ bytes: String.UTF8View,
        from index: inout String.Index,
        before end: String.Index
    ) throws(IETF.RFC.`6570`.Error) -> Int {
        guard index < end, isDigit(bytes[index]), bytes[index] != UInt8(ascii: "0") else {
            throw failure(.prefixLength, at: index, in: bytes)
        }
        var length = 0
        var digits = 0
        while index < end, isDigit(bytes[index]) {
            guard digits < 4 else { throw failure(.prefixLength, at: index, in: bytes) }
            length = length * 10 + Int(bytes[index] - UInt8(ascii: "0"))
            digits += 1
            index = bytes.index(after: index)
        }
        return length
    }
}
