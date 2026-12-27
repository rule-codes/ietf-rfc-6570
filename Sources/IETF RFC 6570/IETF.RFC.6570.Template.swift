import Buffer_Linear
import Buffer_Sharing
import Hash_Table_Indexed
public import IETF_RFC_3986

extension IETF.RFC.`6570` {

    public struct Template: Hashable, Sendable {

        public let value: String

        internal let components: [Component]

        public init(_ value: String) throws(IETF.RFC.`6570`.Error) {
            self.value = value
            self.components = try Self.parse(value)
        }

        internal init(value: String, components: [Component]) {
            self.value = value
            self.components = components
        }
    }
}

extension IETF.RFC.`6570`.Template: CustomStringConvertible {
    public var description: String { value }
}

extension IETF.RFC.`6570`.Template: RawRepresentable {
    public var rawValue: String { value }

    public init?(rawValue: String) {
        do throws(IETF.RFC.`6570`.Error) {
            try self.init(rawValue)
        } catch {
            return nil
        }
    }
}

extension IETF.RFC.`6570`.Template {

    public func expand(variables: [String: IETF.RFC.`6570`.Variable]) -> IETF.RFC.`3986`.URI {
        var result = ""

        for component in components {
            switch component {
            case .literal(let literal):
                result += Self.percentEncode(literal, allowReserved: true)

            case .expression(let expression):
                let expanded = expandExpression(expression, variables: variables)
                result += expanded
            }
        }

        return IETF.RFC.`3986`.URI(unchecked: result)
    }

    private func expandExpression(
        _ expression: Expression,
        variables: [String: IETF.RFC.`6570`.Variable]
    ) -> String {
        let op = expression.op
        var results: [String] = []

        for varspec in expression.varspecs {
            guard let value = variables[varspec.name], value.isDefined else {

                continue
            }

            let expanded = expandVarSpec(varspec, value: value, operator: op)

            results.append(expanded)
        }

        guard !results.isEmpty else {
            return ""
        }

        let joined = results.joined(separator: op.separator)

        return op.prefix + joined
    }

    private func expandVarSpec(
        _ varspec: VarSpec,
        value: IETF.RFC.`6570`.Variable,
        operator op: IETF.RFC.`6570`.Operator
    ) -> String {
        switch value {
        case .string(let str):
            return expandString(str, varspec: varspec, operator: op)

        case .list(let list):
            return expandList(list, varspec: varspec, operator: op)

        case .dictionary(let dict):
            return expandDictionary(dict, varspec: varspec, operator: op)
        }
    }

    private func expandString(
        _ string: String,
        varspec: VarSpec,
        operator op: IETF.RFC.`6570`.Operator
    ) -> String {
        var value = string

        if case .prefix(let length) = varspec.modifier {
            var remaining = length
            let prefix = value.utf8.prefix { byte in
                guard byte & 0xC0 != 0x80 else { return true }
                guard remaining > 0 else { return false }
                remaining -= 1
                return true
            }
            value = String(Substring(prefix))
        }

        let encoded = Self.percentEncode(value, allowReserved: op.allowReserved)

        guard op.named else {

            return encoded
        }

        return if value.isEmpty && op == .parameter {

            varspec.name
        } else if value.isEmpty {

            "\(varspec.name)="
        } else {

            "\(varspec.name)=\(encoded)"
        }
    }

    private func expandList(
        _ list: [String],
        varspec: VarSpec,
        operator op: IETF.RFC.`6570`.Operator
    ) -> String {
        let encoded = list.map { Self.percentEncode($0, allowReserved: op.allowReserved) }

        guard case .explode = varspec.modifier else {

            let joined = encoded.joined(separator: ",")
            guard op.named else {
                return joined
            }
            return "\(varspec.name)=\(joined)"
        }

        guard op.named else {

            return encoded.joined(separator: op.separator)
        }

        return encoded.map { "\(varspec.name)=\($0)" }.joined(separator: op.separator)
    }

    private func expandDictionary(
        _ dict: Dictionary<String, String>.Ordered.Shared,
        varspec: VarSpec,
        operator op: IETF.RFC.`6570`.Operator
    ) -> String {
        var entries: [(key: String, value: String)] = []
        dict.forEach { key, value in entries.append((key: key, value: value)) }

        guard case .explode = varspec.modifier else {

            var parts: [String] = []
            parts.reserveCapacity(entries.count * 2)
            for (key, value) in entries {
                parts.append(Self.percentEncode(key, allowReserved: op.allowReserved))
                parts.append(Self.percentEncode(value, allowReserved: op.allowReserved))
            }
            let joined = parts.joined(separator: ",")

            guard op.named else {
                return joined
            }
            return "\(varspec.name)=\(joined)"
        }

        var pairs: [String] = []
        pairs.reserveCapacity(entries.count)
        for (key, value) in entries {
            let encodedKey = Self.percentEncode(key, allowReserved: op.allowReserved)
            let encodedValue = Self.percentEncode(value, allowReserved: op.allowReserved)
            pairs.append("\(encodedKey)=\(encodedValue)")
        }
        return pairs.joined(separator: op.separator)
    }

    static func percentEncode(_ string: String, allowReserved: Bool) -> String {
        guard allowReserved else {
            return String(
                decoding: IETF.RFC.`3986`.percentEncode(string.utf8, allowing: .unreserved),
                as: UTF8.self
            )
        }
        let allowed = IETF.RFC.`3986`.ByteSet.unreserved.union(.reserved)
        var result: [UInt8] = []
        result.reserveCapacity(string.utf8.count * 3)
        var rest = ArraySlice(string.utf8)
        while !rest.isEmpty {
            let plain = rest.prefix { $0 != UInt8(ascii: "%") }
            IETF.RFC.`3986`.percentEncode(plain, into: &result, allowing: allowed)
            rest = rest.dropFirst(plain.count)

            let digits = rest.dropFirst().prefix(2)
            if digits.count == 2, digits.allSatisfy(IETF.RFC.`3986`.Grammar.isHexDigit) {
                result.append(contentsOf: rest.prefix(3))
                rest = rest.dropFirst(3)
            } else {
                IETF.RFC.`3986`.percentEncode(rest.prefix(1), into: &result, allowing: allowed)
                rest = rest.dropFirst()
            }
        }
        return String(decoding: result, as: UTF8.self)
    }
}

extension IETF.RFC.`6570`.Template {

    public func expand(_ variables: [String: String]) -> IETF.RFC.`3986`.URI {
        let wrapped = variables.mapValues { IETF.RFC.`6570`.Variable.string($0) }
        return expand(variables: wrapped)
    }
}
