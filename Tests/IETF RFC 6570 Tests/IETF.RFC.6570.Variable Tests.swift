import IETF_RFC_6570
import Testing

@Suite
struct `IETF.RFC.6570.Variable Tests` {
    @Test
    func `equal values are one member of a set`() {
        let values: Set<IETF.RFC.`6570`.Variable> = [
            "red", "red",
            ["red", "green"], ["red", "green"],
            ["a": "1", "b": "2"], ["a": "1", "b": "2"],
        ]

        #expect(values.count == 3)
    }

    @Test
    func `the order of a dictionary's pairs is part of its value`() {
        let ascending: IETF.RFC.`6570`.Variable = ["a": "1", "b": "2"]
        let descending: IETF.RFC.`6570`.Variable = ["b": "2", "a": "1"]
        let shorter: IETF.RFC.`6570`.Variable = ["a": "1"]

        #expect(ascending != descending)
        #expect(ascending != shorter)
    }

    @Test
    func `values of different kinds are never equal`() {
        let string: IETF.RFC.`6570`.Variable = "a"
        let list: IETF.RFC.`6570`.Variable = ["a"]

        #expect(string != list)
    }
}
