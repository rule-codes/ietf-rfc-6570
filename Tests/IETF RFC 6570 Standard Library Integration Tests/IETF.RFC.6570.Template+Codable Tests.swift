import Foundation
import IETF_RFC_6570
import IETF_RFC_6570_Standard_Library_Integration
import Testing

@Suite
struct `IETF.RFC.6570.Template+Codable Tests` {

    @Test
    func `Template round-trips through JSON as its string`() throws {
        let template = try IETF.RFC.`6570`.Template("/users/{id}{?page}")
        let data = try JSONEncoder().encode(template)
        #expect(String(decoding: data, as: UTF8.self) == #""\/users\/{id}{?page}""#)
        let decoded = try JSONDecoder().decode(IETF.RFC.`6570`.Template.self, from: data)
        #expect(decoded.value == template.value)
    }
}
