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

        IETF.RFC.`6570`.Template.scan(value) { segment in
            switch segment {
            case .component(let component):
                let template = IETF.RFC.`6570`.Template(value: value, components: [component])
                text += template.expand(variables: variables).value

            case .unexpanded(let unexpanded, let error):
                text += String(unexpanded)
                errors.append(error)
            }
        }

        self.init(text: text, errors: errors)
    }
}
