extension IETF.RFC.`6570`.Template.Matcher.Pattern {

    struct Pair: Hashable {
        let low: Int
        let high: Int

        init(_ one: Int, _ other: Int) {
            low = min(one, other)
            high = max(one, other)
        }
    }
}
