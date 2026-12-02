import Testing

@testable import IETF_RFC_6570

enum `Prefix Tests` {}

extension `Prefix Tests` {
    @Suite
    struct `Prefix Modifier Deep Dive` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Prefix Tests`.`Prefix Modifier Deep Dive`.Unit {

    @Test
    func `Prefix counts characters correctly`() throws {
        let template = try IETF.RFC.`6570`.Template("{var:3}")

        var result = template.expand(variables: ["var": "value"])
        #expect(result.value == "val")

        result = template.expand(variables: ["var": "👨‍👩‍👧‍👦ABC"])
        #expect(result.value == "%F0%9F%91%A8%E2%80%8D%F0%9F%91%A9")
    }

    @Test
    func `Prefix modifier supports up to 9999`() throws {
        let template = try IETF.RFC.`6570`.Template("{var:9999}")
        let result = template.expand(variables: ["var": "test"])
        #expect(result.value == "test")
    }

    @Test
    func `Five-digit prefix should fail`() {

        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("{var:10001}")
        }
    }
}
