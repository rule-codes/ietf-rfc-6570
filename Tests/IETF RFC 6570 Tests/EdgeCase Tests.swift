import Testing

@testable import IETF_RFC_6570

enum `EdgeCase Tests` {}

extension `EdgeCase Tests` {
    @Suite
    struct `RFC 6570 Edge Cases and Compliance Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `EdgeCase Tests`.`RFC 6570 Edge Cases and Compliance Tests`.Unit {

    @Test
    func `Percent character must be encoded as %25`() throws {
        let template = try IETF.RFC.`6570`.Template("{var}")
        let result = template.expand(variables: ["var": "50%"])
        #expect(result.value == "50%25")
    }

    @Test
    func `Percent character in reserved expansion`() throws {
        let template = try IETF.RFC.`6570`.Template("{+var}")
        let result = template.expand(variables: ["var": "50%"])
        #expect(result.value == "50%25")
    }

    @Test
    func `Space must be encoded as %20`() throws {
        let templateNormal = try IETF.RFC.`6570`.Template("{var}")
        let templateReserved = try IETF.RFC.`6570`.Template("{+var}")

        let resultNormal = templateNormal.expand(variables: ["var": "hello world"])
        let resultReserved = templateReserved.expand(variables: ["var": "hello world"])

        #expect(resultNormal.value == "hello%20world")
        #expect(resultReserved.value == "hello%20world")
    }

    @Test(.tags(.`section 3.2.1`))
    func `Unreserved characters pass through unencoded`() throws {
        let template = try IETF.RFC.`6570`.Template("{var}")
        let unreserved = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
        let result = template.expand(["var": unreserved])
        #expect(result.value == unreserved)
    }

    @Test
    func `Reserved characters encoded in normal expansion`() throws {
        let template = try IETF.RFC.`6570`.Template("{var}")
        let result = template.expand(variables: ["var": ":/?#[]@!$&'()*+,;="])

        #expect(result.value.contains("%"))
    }

    @Test
    func `Reserved characters allowed in reserved expansion`() throws {
        let template = try IETF.RFC.`6570`.Template("{+var}")
        let reserved = ":/?#[]@!$&'()*+,;="
        let result = template.expand(["var": reserved])

        #expect(result.value == reserved)
    }

    @Test
    func `Exclamation mark in reserved expansion`() throws {
        let templateNormal = try IETF.RFC.`6570`.Template("{var}")
        let templateReserved = try IETF.RFC.`6570`.Template("{+var}")

        let resultNormal = templateNormal.expand(variables: ["var": "Hello!"])
        let resultReserved = templateReserved.expand(variables: ["var": "Hello!"])

        #expect(resultNormal.value == "Hello%21")
        #expect(resultReserved.value == "Hello!")
    }

    @Test
    func `Prefix modifier counts Unicode code points, not bytes`() throws {
        let template = try IETF.RFC.`6570`.Template("{var:3}")

        let resultAscii = template.expand(variables: ["var": "Hello"])
        #expect(resultAscii.value == "Hel")

        let resultUnicode = template.expand(variables: ["var": "你好世界"])
        #expect(resultUnicode.value == "%E4%BD%A0%E5%A5%BD%E4%B8%96")
    }

    @Test
    func `Prefix modifier larger than string length`() throws {
        let template = try IETF.RFC.`6570`.Template("{var:100}")
        let result = template.expand(variables: ["var": "short"])
        #expect(result.value == "short")
    }

    @Test(.tags(.`section 3.2.1`))
    func `Empty string is defined per RFC 6570`() throws {
        let template = try IETF.RFC.`6570`.Template("{?var}")
        let result = template.expand(variables: ["var": ""])
        #expect(result.value == "?var=")
    }

    @Test(.tags(.`section 3.2.1`))
    func `Empty list is undefined`() throws {
        let template = try IETF.RFC.`6570`.Template("{?list}")
        let result = template.expand(variables: ["list": .list([])])
        #expect(result.value.isEmpty)
    }

    @Test(.tags(.`section 3.2.1`))
    func `Empty dictionary is undefined`() throws {
        let template = try IETF.RFC.`6570`.Template("{?dict}")
        let result = template.expand(variables: ["dict": .dictionary([:])])
        #expect(result.value.isEmpty)
    }

    @Test(.tags(.`section 3.2.1`))
    func `Missing variable is undefined`() throws {
        let template = try IETF.RFC.`6570`.Template("{?var}")
        let result = template.expand(variables: [:])
        #expect(result.value.isEmpty)
    }

    @Test(.tags(.`section 2`, .`rule URI-Template`))
    func `Unclosed brace throws error`() {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("{var")
        }
    }

    @Test(.tags(.`section 2`, .`rule URI-Template`))
    func `Unexpected closing brace throws error`() {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("test}")
        }
    }

    @Test(.tags(.`section 2.2`, .`rule expression`, .`rule operator`, .`rule op-level2`, .`rule op-level3`, .`rule op-reserve`))
    func `Empty expression throws error`() {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("{}")
        }
    }

    @Test(.tags(.`section 2.2`, .`rule expression`, .`rule operator`, .`rule op-level2`, .`rule op-level3`, .`rule op-reserve`), arguments: ["{=var}", "{,var}", "{!var}", "{@var}", "{|var}"])
    func `An operator reserved for extensions is refused`(template: String) {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template(template)
        }
    }

    @Test
    func `Variable name with underscore is valid`() throws {
        let template = try IETF.RFC.`6570`.Template("{var_name}")
        let result = template.expand(variables: ["var_name": "test"])
        #expect(result.value == "test")
    }

    @Test
    func `Variable name with dot is valid`() throws {
        let template = try IETF.RFC.`6570`.Template("{var.name}")
        let result = template.expand(variables: ["var.name": "test"])
        #expect(result.value == "test")
    }

    @Test
    func `Variable name with percent-encoding is valid`() throws {

        let template = try IETF.RFC.`6570`.Template("{var%20name}")
        let result = template.expand(variables: ["var%20name": "test"])
        #expect(result.value == "test")
    }

    @Test
    func `Variable name with hyphen is invalid`() {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("{var-name}")
        }
    }

    @Test
    func `Zero-length prefix is invalid`() {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("{var:0}")
        }
    }

    @Test
    func `Non-numeric prefix is invalid`() {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("{var:abc}")
        }
    }

    @Test
    func `Negative prefix is invalid`() {
        #expect(throws: IETF.RFC.`6570`.Error.self) {
            try IETF.RFC.`6570`.Template("{var:-5}")
        }
    }

    @Test
    func `Multiple undefined variables in expression`() throws {
        let template = try IETF.RFC.`6570`.Template("{?x,y,z}")
        let result = template.expand(variables: ["y": "2"])
        #expect(result.value == "?y=2")
    }

    @Test
    func `All undefined variables produce empty result`() throws {
        let template = try IETF.RFC.`6570`.Template("{?x,y,z}")
        let result = template.expand(variables: [:])
        #expect(result.value.isEmpty)
    }

    @Test
    func `Fragment operator with empty value`() throws {
        let template = try IETF.RFC.`6570`.Template("{#var}")
        let result = template.expand(variables: ["var": ""])
        #expect(result.value == "#")
    }

    @Test
    func `List with empty string elements`() throws {
        let template = try IETF.RFC.`6570`.Template("{list}")
        let result = template.expand(variables: ["list": .list(["a", "", "c"])])
        #expect(result.value == "a,,c")
    }

    @Test
    func `Dictionary with empty values`() throws {
        let template = try IETF.RFC.`6570`.Template("{?keys*}")
        let result = template.expand(variables: [
            "keys": .dictionary(["a": "1", "b": "", "c": "3"])
        ])

        #expect(result.value.contains("b="))
    }

    @Test
    func `List explode with path operator`() throws {
        let template = try IETF.RFC.`6570`.Template("{/list*}")
        let result = template.expand(variables: ["list": .list(["a", "b", "c"])])
        #expect(result.value == "/a/b/c")
    }

    @Test
    func `Slash in path segment is encoded`() throws {
        let template = try IETF.RFC.`6570`.Template("{/var}")
        let result = template.expand(variables: ["var": "a/b"])
        #expect(result.value == "/a%2Fb")
    }

    @Test
    func `Equals in query value is encoded`() throws {
        let template = try IETF.RFC.`6570`.Template("{?var}")
        let result = template.expand(variables: ["var": "a=b"])
        #expect(result.value == "?var=a%3Db")
    }

    @Test
    func `Ampersand in query value is encoded`() throws {
        let template = try IETF.RFC.`6570`.Template("{?var}")
        let result = template.expand(variables: ["var": "a&b"])
        #expect(result.value == "?var=a%26b")
    }

    @Test(.tags(.`section 3.2`))
    func `Multiple expressions with different operators`() throws {
        let template = try IETF.RFC.`6570`.Template("{/path}{?query}{#fragment}")
        let result = template.expand(variables: [
            "path": "search",
            "query": "test",
            "fragment": "section",
        ])
        #expect(result.value == "/search?query=test#section")
    }

    @Test(.tags(.`section 2`, .`rule URI-Template`))
    func `Adjacent expressions`() throws {
        let template = try IETF.RFC.`6570`.Template("{var1}{var2}")
        let result = template.expand(variables: [
            "var1": "hello",
            "var2": "world",
        ])
        #expect(result.value == "helloworld")
    }
}
