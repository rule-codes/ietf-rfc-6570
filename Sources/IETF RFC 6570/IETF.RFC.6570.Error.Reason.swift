extension IETF.RFC.`6570`.Error {

    public enum Reason: Hashable, Sendable {

        case literalCharacter

        case percentEncoding

        case unclosedExpression

        case reservedOperator

        case missingVariableName

        case variableNameCharacter

        case variableNameDot

        case prefixLength

        case afterModifier

        case prefixOnComposite
    }
}

extension IETF.RFC.`6570`.Error.Reason: CustomStringConvertible {
    public var description: String {
        switch self {
        case .literalCharacter:
            return "a character that literal text cannot hold"

        case .percentEncoding:
            return "a % that two hexadecimal digits do not follow"

        case .unclosedExpression:
            return "an expression that no } closes"

        case .reservedOperator:
            return "an operator reserved for extensions"

        case .missingVariableName:
            return "a missing variable name"

        case .variableNameCharacter:
            return "a character that a variable name cannot hold"

        case .variableNameDot:
            return "a dot that does not stand between two characters of a variable name"

        case .prefixLength:
            return "a prefix length that is not a number from 1 to 9999 without leading zeros"

        case .afterModifier:
            return "a character after a modifier"

        case .prefixOnComposite:
            return "a prefix length on a list or an associative array"
        }
    }
}
