extension IETF.RFC.`6570`.Template {

    internal enum Segment {
        case component(Component)
        case unexpanded(Substring, IETF.RFC.`6570`.Error)
    }
}
