import IETF_RFC_3986

extension IETF.RFC.`6570`.Template.Matcher.Pattern {

    struct Position: Sendable {
        let bytes: IETF.RFC.`3986`.ByteSet
        let role: Role
        var next: [Int] = []
    }
}
