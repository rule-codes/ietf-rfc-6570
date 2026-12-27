extension IETF.RFC.`6570`.Template {

    internal enum Component: Hashable, Sendable {
        case literal(String)
        case expression(Expression)
    }
}

extension IETF.RFC.`6570`.Template.Component {

    func prefixesComposite(in variables: [String: IETF.RFC.`6570`.Variable]) -> Bool {
        guard case .expression(let expression) = self else { return false }
        return expression.varspecs.contains { varspec in
            guard case .prefix = varspec.modifier, let value = variables[varspec.name] else { return false }
            return switch value {
            case .string: false
            case .list, .dictionary: value.isDefined
            }
        }
    }
}
