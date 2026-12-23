public import IETF_RFC_3986

extension IETF.RFC.`6570`.Template {

    public struct Matcher: Sendable {

        public let template: IETF.RFC.`6570`.Template

        let pattern: Pattern

        public init(_ template: IETF.RFC.`6570`.Template) throws(Error) {
            for case .expression(let expression) in template.components {
                for varspec in expression.varspecs where varspec.modifier != nil {
                    throw .modifier(variable: varspec.name)
                }
            }
            let pattern = Pattern(template.components)
            guard !pattern.isAmbiguous else { throw .ambiguous }
            self.template = template
            self.pattern = pattern
        }
    }
}

extension IETF.RFC.`6570`.Template.Matcher {

    public func match(_ uri: IETF.RFC.`3986`.URI) -> [String: String]? {
        guard let texts = pattern.texts(in: uri.value.utf8) else { return nil }

        var values: [String: String] = [:]
        var undefined: Set<String> = []
        var empty: Set<String> = []

        for (variable, text) in zip(pattern.variables, texts) {
            guard let text else {
                if variable.isBare {
                    empty.insert(variable.name)
                } else {
                    undefined.insert(variable.name)
                }
                continue
            }
            guard let value = variable.decode(text) else { return nil }
            if let known = values[variable.name], !known.utf8.elementsEqual(value.utf8) { return nil }
            values[variable.name] = value
        }

        guard undefined.allSatisfy({ values[$0] == nil }) else { return nil }
        for name in empty where !undefined.contains(name) {
            guard values[name, default: ""].isEmpty else { return nil }
            values[name] = ""
        }
        return values
    }
}
