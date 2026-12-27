import ASCII
import IETF_RFC_3986
import IETF_RFC_3987
import Index

extension IETF.RFC.`6570`.Template {

    internal static func parse(_ template: String) throws(IETF.RFC.`6570`.Error) -> [Component] {
        var components: [Component] = []
        try scan(template) { segment throws(IETF.RFC.`6570`.Error) in
            switch segment {
            case .component(let component, _):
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
        var rest = template.utf8[...]
        while !rest.isEmpty {
            let literal = rest
            var invalid: IETF.RFC.`6570`.Error? = nil
            do throws(IETF.RFC.`6570`.Error) {
                try dropLiteral(from: &rest, of: template)
            } catch {
                invalid = error
            }
            let text = literal.dropLast(rest.count)
            if !text.isEmpty {
                try visit(.component(.literal(String(Substring(text))), Substring(text)))
            }
            if let invalid {
                try visit(.unexpanded(Substring(rest), invalid))
                return
            }

            let expression = rest
            guard !expression.isEmpty else { return }
            let closing = expression.drop { $0 != UInt8(ascii: "}") }
            guard !closing.isEmpty else {
                let error = failure(.unclosedExpression, at: expression, of: template)
                try visit(.unexpanded(Substring(expression), error))
                return
            }
            rest = closing.dropFirst()

            let source = Substring(expression.dropLast(rest.count))
            let segment: Segment
            do throws(IETF.RFC.`6570`.Error) {
                segment = .component(.expression(try parseExpression(expression.dropFirst(), of: template)), source)
            } catch {
                segment = .unexpanded(source, error)
            }
            try visit(segment)
        }
    }

    private static func failure(
        _ reason: IETF.RFC.`6570`.Error.Reason,
        at rest: Substring.UTF8View,
        of template: String
    ) -> IETF.RFC.`6570`.Error {
        let read = template.utf8.dropLast(rest.count)
        return IETF.RFC.`6570`.Error(reason, at: Index<UInt8>(Ordinal(UInt(read.count))))
    }

    private static func dropLiteral(
        from rest: inout Substring.UTF8View,
        of template: String
    ) throws(IETF.RFC.`6570`.Error) {
        while true {
            rest = rest.drop(while: isLiteral)
            guard let byte = rest.first, byte != UInt8(ascii: "{") else { return }
            if byte == UInt8(ascii: "%") {
                try dropTriplet(from: &rest, of: template)
                continue
            }
            guard let scalar = firstScalar(of: rest),
                IETF.RFC.`3987`.Grammar.isUCSChar(scalar) || IETF.RFC.`3987`.Grammar.isIPrivate(scalar)
            else {
                throw failure(.literalCharacter, at: rest, of: template)
            }
            rest = rest.dropFirst().drop { $0 & 0xC0 == 0x80 }
        }
    }

    private static func firstScalar(of text: Substring.UTF8View) -> Unicode.Scalar? {
        Substring(text).unicodeScalars.first
    }

    private static func isLiteral(_ byte: UInt8) -> Bool {
        switch byte {
        case 0x21, 0x23, 0x24, 0x26...0x3B, 0x3D, 0x3F...0x5B, 0x5D, 0x5F, 0x61...0x7A, 0x7E: true
        default: false
        }
    }

    private static func dropTriplet(
        from rest: inout Substring.UTF8View,
        of template: String
    ) throws(IETF.RFC.`6570`.Error) {
        let digits = rest.dropFirst().prefix(2)
        guard digits.count == 2, digits.allSatisfy(IETF.RFC.`3986`.Grammar.isHexDigit) else {
            throw failure(.percentEncoding, at: rest, of: template)
        }
        rest = rest.dropFirst(3)
    }

    private static func isDigit(_ byte: UInt8) -> Bool {
        UInt8(ascii: "0") <= byte && byte <= UInt8(ascii: "9")
    }

    private static func parseExpression(
        _ text: Substring.UTF8View,
        of template: String
    ) throws(IETF.RFC.`6570`.Error) -> Expression {
        var rest = text
        var op = IETF.RFC.`6570`.Operator.simple

        if let first = rest.first, !isVariableCharacter(first) {
            if let found = IETF.RFC.`6570`.Operator(rawValue: String(Character(Unicode.Scalar(first)))) {
                op = found
                rest = rest.dropFirst()
            } else {
                switch first {
                case UInt8(ascii: "="), UInt8(ascii: ","), UInt8(ascii: "!"), UInt8(ascii: "@"), UInt8(ascii: "|"): throw failure(.reservedOperator, at: rest, of: template)
                default: break
                }
            }
        }

        var varspecs: [VarSpec] = []
        while true {
            varspecs.append(try parseVarSpec(from: &rest, of: template))
            guard rest.first == UInt8(ascii: ",") else { return Expression(op: op, varspecs: varspecs) }
            rest = rest.dropFirst()
        }
    }

    private static func parseVarSpec(
        from rest: inout Substring.UTF8View,
        of template: String
    ) throws(IETF.RFC.`6570`.Error) -> VarSpec {
        let text = rest
        switch rest.first {
        case UInt8(ascii: "}"), UInt8(ascii: ","), UInt8(ascii: ":"), UInt8(ascii: "*"):
            throw failure(.missingVariableName, at: rest, of: template)

        case UInt8(ascii: "."):
            throw failure(.variableNameDot, at: rest, of: template)

        default:
            try dropVariableCharacters(from: &rest, of: template)
        }
        while rest.first == UInt8(ascii: ".") {
            let dot = rest
            rest = rest.dropFirst()
            let following = rest.count
            try dropVariableCharacters(from: &rest, of: template)
            guard rest.count != following else {
                throw failure(.variableNameDot, at: dot, of: template)
            }
        }
        let name = String(Substring(text.dropLast(rest.count)))

        var modifier: IETF.RFC.`6570`.Modifier? = nil
        if rest.first == UInt8(ascii: "*") {
            modifier = .explode
            rest = rest.dropFirst()
        } else if rest.first == UInt8(ascii: ":") {
            rest = rest.dropFirst()
            modifier = .prefix(try parsePrefixLength(from: &rest, of: template))
        }

        guard rest.first == UInt8(ascii: "}") || rest.first == UInt8(ascii: ",") else {
            let reason: IETF.RFC.`6570`.Error.Reason =
                modifier == nil ? .variableNameCharacter : .afterModifier
            throw failure(reason, at: rest, of: template)
        }

        return VarSpec(name: name, modifier: modifier)
    }

    private static func dropVariableCharacters(
        from rest: inout Substring.UTF8View,
        of template: String
    ) throws(IETF.RFC.`6570`.Error) {
        rest = rest.drop(while: isVariableCharacter)
        while rest.first == UInt8(ascii: "%") {
            try dropTriplet(from: &rest, of: template)
            rest = rest.drop(while: isVariableCharacter)
        }
    }

    private static func isVariableCharacter(_ byte: UInt8) -> Bool {
        ASCII.Classification.isAlphanumeric(byte) || byte == UInt8(ascii: "_")
    }

    private static func parsePrefixLength(
        from rest: inout Substring.UTF8View,
        of template: String
    ) throws(IETF.RFC.`6570`.Error) -> Int {
        let digits = rest.prefix(4).prefix(while: isDigit)
        guard digits.first != UInt8(ascii: "0"), let length = Int(Substring(digits)) else {
            throw failure(.prefixLength, at: rest, of: template)
        }
        rest = rest.dropFirst(digits.count)
        if let next = rest.first, isDigit(next) {
            throw failure(.prefixLength, at: rest, of: template)
        }
        return length
    }
}
