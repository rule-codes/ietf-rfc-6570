import IETF_RFC_6570
import Testing

private typealias Template = IETF.RFC.`6570`.Template
private typealias Failure = IETF.RFC.`6570`.Error

@Suite
struct `Parsing Tests` {

    @Test(
        .tags(.`section 2.1`, .`rule literals`, .`section 2.3`, .`rule varname`, .`rule varchar`, .`section 2.4.1`, .`rule max-length`, .`section 3`),
        arguments: [
            ("a b", Failure(.literalCharacter, at: 1)),
            ("a<b", Failure(.literalCharacter, at: 1)),
            ("a\"b", Failure(.literalCharacter, at: 1)),
            ("a|b", Failure(.literalCharacter, at: 1)),
            ("a%zz", Failure(.percentEncoding, at: 1)),
            ("{x}a%4", Failure(.percentEncoding, at: 4)),
            ("a\u{7F}", Failure(.literalCharacter, at: 1)),
            ("a\u{FFF0}", Failure(.literalCharacter, at: 1)),
            ("test}", Failure(.literalCharacter, at: 4)),
            ("{.a.}", Failure(.variableNameDot, at: 3)),
            ("{a..b}", Failure(.variableNameDot, at: 2)),
            ("{..a}", Failure(.variableNameDot, at: 2)),
            ("{a%zz}", Failure(.percentEncoding, at: 2)),
            ("{x:01}", Failure(.prefixLength, at: 3)),
            ("{x:+1}", Failure(.prefixLength, at: 3)),
            ("{x:10000}", Failure(.prefixLength, at: 7)),
            ("{x:}", Failure(.prefixLength, at: 3)),
            ("{x:3*}", Failure(.afterModifier, at: 4)),
            ("ab{x", Failure(.unclosedExpression, at: 2)),
            ("{}", Failure(.missingVariableName, at: 1)),
            ("{a,}", Failure(.missingVariableName, at: 3)),
            ("{var-name}", Failure(.variableNameCharacter, at: 4)),
            ("{=a}", Failure(.reservedOperator, at: 1)),
        ]
    )
    func `a template outside the grammar is refused at the place where it is wrong`(
        value: String,
        expected: IETF.RFC.`6570`.Error
    ) {
        #expect(throws: expected) { try Template(value) }
    }

    @Test(
        .tags(.`section 2.1`, .`rule literals`, .`section 2.3`, .`rule varname`, .`rule varchar`, .`section 2.4.1`, .`rule max-length`),
        arguments: ["!#$&'()*+,-./:;=?@[]_~", "a%41b", "\u{E9}\u{E000}\u{10FFFD}", "{a.b.c}", "{%41.b%4a:9999}", "{+a*,b:1}"]
    )
    func `a template of the grammar is accepted`(value: String) throws {
        #expect(try Template(value).value == value)
    }

    @Test(.tags(.`section 3`))
    func `an error outside an expression leaves the remainder unexpanded`() {
        let diagnosis = Template.Diagnosis(expanding: "/{x}/a b/{x}", variables: ["x": "1"])
        #expect(diagnosis.text == "/1/a b/{x}")
        #expect(diagnosis.errors == [.init(.literalCharacter, at: 6)])
    }

    @Test(.tags(.`section 3`))
    func `an error in an expression leaves it unexpanded and goes on`() {
        let diagnosis = Template.Diagnosis(expanding: "/{x:0}/{x}/{=y}/{x", variables: ["x": "1"])
        #expect(diagnosis.text == "/{x:0}/1/{=y}/{x")
        #expect(
            diagnosis.errors == [
                .init(.prefixLength, at: 4),
                .init(.reservedOperator, at: 12),
                .init(.unclosedExpression, at: 16),
            ]
        )
    }

    @Test(arguments: ["{keys:1}", "{+keys:1}", "{x,list:2}"])
    func `a prefix on a list or an associative array leaves the expression unexpanded`(expression: String) {
        let diagnosis = Template.Diagnosis(
            expanding: "/\(expression)/{x:1}",
            variables: ["x": "12", "list": ["a"], "keys": ["a": "b"]]
        )
        #expect(diagnosis.text == "/\(expression)/1")
        #expect(diagnosis.errors == [.init(.prefixOnComposite, at: 1)])
    }
}

extension `Parsing Tests` {
    @Test
    func `an error after characters outside ASCII is placed by its UTF-8 byte`() {
        #expect(throws: IETF.RFC.`6570`.Error(.literalCharacter, at: 2)) { try Template("\u{E9} ") }
        #expect(throws: IETF.RFC.`6570`.Error(.variableNameCharacter, at: 1)) { try Template("{\u{E9}}") }
    }
}
