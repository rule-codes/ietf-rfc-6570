import IETF_RFC_3986
import IETF_RFC_6570
import Testing

@Suite
struct `IETF.RFC.6570.Template.Matcher Tests` {
    typealias Template = IETF.RFC.`6570`.Template

    static let examples: [String: String] = [
        "var": "value", "hello": "Hello World!", "half": "50%", "path": "/foo/bar",
        "empty": "", "x": "1024", "y": "768", "who": "fred", "base": "http://example.com/home/",
        "v": "6", "dub": "me/too", "semi": ";",
    ]

    static let accepted = [
        "{var}", "{hello}", "{half}", "O{empty}X", "{x,y}", "{x,hello,y}", "map?{x,y}",
        "{+var}", "{+hello}", "{+half}", "{base}index", "{+base}index", "O{+empty}X",
        "{+path}/here", "here?ref={+path}",
        "{#var}", "{#hello}", "{#half}", "foo{#empty}", "X{#var}", "X{#hello}",
        "{.who}", "X{.var}", "X{.empty}",
        "{/who}", "{/half,who}", "{/who,dub}", "{/var}", "{/var,empty}", "{/var,x}/here",
        "{;who}", "{;half}", "{;empty}", "{;v,empty,who}", "{;x,y}", "{;x,y,empty}",
        "{?who}", "{?half}", "{?x,y}", "{?x,y,empty}",
        "{&who}", "{&half}", "?fixed=yes{&x}", "{&x,y,empty}",
        "/users/{x}.json", "{+base}:{x}", "/{x}/copy/{x}", "/{x}{?x}", "/caf\u{E9}/{x}{?y}{#v}",
    ]

    static let refused = [
        "{x}{y}", "{x}-{y}", "{x}.{y}", "{x}{.y}", "{.x,y}", "{/x}{/y}", "{+x,y}", "{#x,y}",
        "{+x}{?y}", "{+x}{y}", "{+x}/{+y}", "{?x}{+y}",
        "up{+x}{y}/here", "{x}{y}/here", "{x}.{y}/here", "{?x}{+y}/here", "/{+x}/a/{+y}",
    ]

    static func names(in template: String) -> [String] {
        var names: [String] = []
        for part in template.split(separator: "{").dropFirst(template.hasPrefix("{") ? 0 : 1) {
            let body = part.prefix { $0 != "}" }.drop { "+#./;?&".contains($0) }
            names += body.split(separator: ",").map(String.init)
        }
        return names
    }

    static func same(_ one: [String: String]?, _ other: [String: String]) -> Bool {
        guard let one, one.count == other.count else { return false }
        return other.allSatisfy { name, value in
            one[name].map { $0.utf8.elementsEqual(value.utf8) } ?? false
        }
    }

    static func read(_ template: String, _ uri: String) throws -> [String: String]? {
        try Template.Matcher(Template(template)).match(.init(unchecked: uri))
    }
}

struct Seeded: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

extension `IETF.RFC.6570.Template.Matcher Tests` {

    @Test(arguments: accepted)
    func `what expansion wrote from the values of the RFC reads back as those values`(text: String) throws {
        let template = try Template(text)
        let names = Self.names(in: text)
        let values = Self.examples.filter { names.contains($0.key) }

        let read = try Template.Matcher(template).match(template.expand(values))

        #expect(!values.isEmpty)
        #expect(Self.same(read, values))
    }

    @Test(arguments: accepted)
    func `what expansion wrote from random values reads back as those values`(text: String) throws {
        let alphabet = "aF09-._~%:/?#[]@!$&'()*+,;= \"<>{}|\\\u{0}\u{7F}\u{E9}e\u{301}\u{65E5}\u{1F389}".map(String.init)
        var generator = Seeded(state: 6570)
        let template = try Template(text)
        let matcher = try Template.Matcher(template)
        let names = Self.names(in: text)

        for _ in 0..<300 {
            var values: [String: String] = [:]
            for name in names {
                let count = Int.random(in: 0...8, using: &generator)
                values[name] = (0..<count).map { _ in alphabet.randomElement(using: &generator) ?? "" }.joined()
            }
            let uri = template.expand(values)
            let read = try #require(matcher.match(uri))

            #expect(template.expand(read) == uri)
            let holdsTriplet = values.values.contains { IETF.RFC.`3986`.percentDecode($0.utf8).count != $0.utf8.count }
            if !holdsTriplet { #expect(Self.same(read, values), "\(values)") }
        }
    }

    @Test
    func `a template is accepted only when no two assignments of short values share a URI`() throws {
        let short = ["", "a", ".", "-", ",", "/", ":", "?", "=", "a.a", "a-a", "a,a", "/a", "a/a/a", "?y=a", "?x=", ".a", "aa"]

        for text in Self.accepted + Self.refused {
            let template = try Template(text)
            let names = Set(Self.names(in: text)).sorted()
            guard names.count <= 2 else { continue }
            let isAccepted = Self.accepted.contains(text)
            let choices: [String?] = isAccepted ? short : short + [nil]
            var written: Set<String> = []
            var assignments = 0
            for first in choices {
                for second in names.count == 2 ? choices : [nil] {
                    var values: [String: String] = [:]
                    for (name, value) in zip(names, [first, second]) { values[name] = value }
                    written.insert(template.expand(values).value)
                    assignments += 1
                }
            }
            #expect((written.count == assignments) == isAccepted, "\(text)")
        }
    }

    @Test(arguments: refused)
    func `a template whose URI reads in two ways makes no matcher`(text: String) throws {
        let template = try Template(text)
        #expect(throws: Template.Matcher.Error.ambiguous) { try Template.Matcher(template) }
    }

    @Test(arguments: ["{x:3}", "{x*}", "{/y,x*}", "{?x*}", "/{y}{?x:3}"])
    func `a template with a modifier makes no matcher and names the variable`(text: String) throws {
        let template = try Template(text)
        #expect(throws: Template.Matcher.Error.modifier(variable: "x")) { try Template.Matcher(template) }
    }

    @Test
    func `a refusal says why`() {
        #expect(Template.Matcher.Error.modifier(variable: "x").description.contains("variable x"))
        #expect(Template.Matcher.Error.ambiguous.description.contains("more than one way"))
    }

    @Test(arguments: [
        ("/users/{id}", "/users/1/"), ("/users/{id}", "/user/1"), ("/users/{id}", "/users"),
        ("/users/{id}", "/users/1?a=b"), ("/users/{id}", "/users/%4"), ("/users/{id}", "/users/%FF"),
        ("/users/{id}", "/users/\u{E9}"), ("/users/{id}.json", "/users/1.jso"),
        ("{x,y}", "1"), ("{x,y}", "1,2,3"), ("{/x,y}", "/1"),
        ("{?x,y}", "?y=2&x=1"), ("{?x,y}", "?x=1&y=2&z=3"), ("{?x,y}", "?x"), ("{?x,y}", "?"),
        ("{;x}", ";x="), ("{#x}", "x"), ("{+x}", "a b"), ("fixed", "fixe"), ("fixed", ""),
    ])
    func `a URI that almost fits gives no values`(text: String, uri: String) throws {
        #expect(try Self.read(text, uri) == nil)
    }

    @Test
    func `a template without variables fits its own text and gives no variables`() throws {
        #expect(try Self.read("fixed", "fixed") == [:])
        #expect(try Self.read("", "") == [:])
    }

    @Test
    func `an empty value is told from an undefined variable where the URI shows it`() throws {
        #expect(try Self.read("{?x,y}", "?y=") == ["y": ""])
        #expect(try Self.read("{?x,y}", "") == [:])
        #expect(try Self.read("{;x}", ";x") == ["x": ""])
        #expect(try Self.read("{/x}", "/") == ["x": ""])
        #expect(try Self.read("{/x}", "") == [:])
        #expect(try Self.read("{x,y}", ",") == ["x": "", "y": ""])
        #expect(try Self.read("{x,y}", "") == [:])
        #expect(try Self.read("/{x}", "/") == ["x": ""])
    }

    @Test
    func `a variable twice in one template has one value`() throws {
        #expect(try Self.read("/{x}/copy/{x}", "/a/copy/a") == ["x": "a"])
        #expect(try Self.read("/{x}/copy/{x}", "/a/copy/b") == nil)
        #expect(try Self.read("/{x}/copy/{x}", "/a/copy/") == nil)
        #expect(try Self.read("/{x}/copy/{x}", "/%C3%A9/copy/e%CC%81") == nil)
        #expect(try Self.read("/{x}{?x}", "/?x=") == ["x": ""])
        #expect(try Self.read("/{x}{?x}", "/") == [:])
        #expect(try Self.read("/{x}{?x}", "/a") == nil)
        #expect(try Self.read("/{x}{?x}", "/?x=a") == nil)
    }

    @Test
    func `percent-encoding is undone as the operator wrote it`() throws {
        #expect(try Self.read("{x}", "a%2Fb%252F%c3%a9%7E") == ["x": "a/b%2F\u{E9}~"])
        #expect(try Self.read("{+x}", "a/b%20c%25") == ["x": "a/b c%"])
        #expect(try Self.read("{+x}", "%2F%41%2541") == ["x": "%2F%41%2541"])
        #expect(try Self.read("{+x}", "%FF%C3%C3%A9") == ["x": "%FF%C3\u{E9}"])
        #expect(try Self.read("{#x}", "#%F0%9F%8E%89%E6%97") == ["x": "\u{1F389}%E6%97"])
    }

    @Test
    func `a literal is written in the percent-encoding that a URI allows`() throws {
        let template = try Template("/caf\u{E9}/%C3%A9/{x}")
        #expect(template.expand(["x": "1"]).value == "/caf%C3%A9/%C3%A9/1")
        #expect(try Template.Matcher(template).match(.init(unchecked: "/caf%C3%A9/%C3%A9/1")) == ["x": "1"])
    }

    @Test
    func `a matcher keeps the template it was made from`() throws {
        let template = try Template("/{x}")
        #expect(try Template.Matcher(template).template == template)
    }
}
