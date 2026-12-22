import IETF_RFC_6570
import Testing

@Suite
struct `IETF.RFC.6570.Template Tests` {
    @Test
    func `a template describes itself as the text it was made from`() throws {
        let template = try IETF.RFC.`6570`.Template("/users{/id}{?page}")

        #expect(template.description == "/users{/id}{?page}")
        #expect(template.rawValue == "/users{/id}{?page}")
        #expect(IETF.RFC.`6570`.Template(rawValue: template.rawValue) == template)
    }

    @Test
    func `a raw value with an unclosed expression makes no template`() {
        #expect(IETF.RFC.`6570`.Template(rawValue: "{id") == nil)
    }
}
