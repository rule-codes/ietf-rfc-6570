extension IETF.RFC.`6570`.Template.Matcher {

    public enum Error: Swift::Error, Hashable, Sendable, CustomStringConvertible {

        case modifier(variable: String)

        case ambiguous
    }
}

extension IETF.RFC.`6570`.Template.Matcher.Error {
    public var description: String {
        switch self {
        case .modifier(let variable):
            return "The modifier of the variable \(variable) does not keep its value"

        case .ambiguous:
            return "A URI of this template can be read in more than one way"
        }
    }
}
