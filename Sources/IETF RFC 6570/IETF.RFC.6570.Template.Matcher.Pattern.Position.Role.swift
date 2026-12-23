extension IETF.RFC.`6570`.Template.Matcher.Pattern.Position {

    enum Role: Sendable {
        case text
        case opening(Range<Int>)
        case value(Int)
    }
}
