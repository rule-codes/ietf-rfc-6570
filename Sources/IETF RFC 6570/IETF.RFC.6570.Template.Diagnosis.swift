import Index

extension IETF.RFC.`6570`.Template {

    public struct Diagnosis: Hashable, Sendable {

        public let text: String

        public let errors: [IETF.RFC.`6570`.Error]
    }
}

extension IETF.RFC.`6570`.Template.Diagnosis {

    public init(expanding value: String, variables: [String: IETF.RFC.`6570`.Variable]) {
        var text = ""
        var errors: [IETF.RFC.`6570`.Error] = []
        var offset: UInt = 0

        IETF.RFC.`6570`.Template.scan(value) { segment in
            switch segment {
            case .component(let component, let source):
                if component.prefixesComposite(in: variables) {
                    text += String(source)
                    errors.append(IETF.RFC.`6570`.Error(.prefixOnComposite, at: Index<UInt8>(Ordinal(offset))))
                } else {
                    let template = IETF.RFC.`6570`.Template(value: value, components: [component])
                    text += template.expand(variables: variables).value
                }
                offset += UInt(source.utf8.count)

            case .unexpanded(let unexpanded, let error):
                text += String(unexpanded)
                errors.append(error)
                offset += UInt(unexpanded.utf8.count)
            }
        }

        self.init(text: text, errors: errors)
    }
}
