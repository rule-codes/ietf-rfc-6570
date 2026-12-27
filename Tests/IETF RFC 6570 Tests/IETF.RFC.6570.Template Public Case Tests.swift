import Byte
import Foundation
import IETF_RFC_6570
import IETF_RFC_8259
import Testing

@Suite
struct `IETF.RFC.6570.Template Public Case Tests` {

    static func groups(_ file: String) throws -> IETF.RFC.`8259`.Object {
        let url = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Fixtures/uritemplate-test/\(file)")
        let bytes = try Data(contentsOf: url).map { Byte($0) }
        let value = try IETF.RFC.`8259`.Decode.parse(bytes)
        return try #require(value.object)
    }

    static func text(_ value: IETF.RFC.`8259`.Value) throws -> String {
        switch value {
        case .string(let string): string
        case .number(let number): number.description
        default: try #require(value.string)
        }
    }

    static func variables(_ object: IETF.RFC.`8259`.Object) throws -> [String: IETF.RFC.`6570`.Variable] {
        var variables: [String: IETF.RFC.`6570`.Variable] = [:]
        for (name, value) in object {
            switch value {
            case .null:
                continue

            case .array(let elements):
                variables[name] = .list(try elements.map(text))

            case .object(let members):
                var ordered: Dictionary<String, String>.Ordered.Shared = .init()
                for (key, member) in members {
                    ordered.insert(key: key, value: try text(member))
                }
                variables[name] = .dictionary(ordered)

            default:
                variables[name] = .string(try text(value))
            }
        }
        return variables
    }

    static func meets(
        _ expected: IETF.RFC.`8259`.Value,
        template: String,
        variables: [String: IETF.RFC.`6570`.Variable]
    ) throws -> Bool {
        let diagnosis = IETF.RFC.`6570`.Template.Diagnosis(expanding: template, variables: variables)
        if case .bool(false) = expected {
            return !diagnosis.errors.isEmpty
        }
        let accepted = try expected.array.map { try $0.map(text) } ?? [text(expected)]
        let expansion = try IETF.RFC.`6570`.Template(template).expand(variables: variables).value
        return diagnosis.errors.isEmpty && diagnosis.text == expansion && accepted.contains(expansion)
    }

    @Test(
        arguments: [
            ("spec-examples.json", 64),
            ("spec-examples-by-section.json", 117),
            ("extended-tests.json", 53),
            ("negative-tests.json", 36),
        ]
    )
    func `every public case of the file is met`(file: String, count: Int) throws {
        var run = 0
        var differing: [String] = []
        for (name, group) in try Self.groups(file) {
            let variables = try Self.variables(try #require(group["variables"]?.object))
            for testcase in try #require(group["testcases"]?.array) {
                let pair = try #require(testcase.array)
                try #require(pair.count == 2)
                let template = try #require(pair[0].string)
                run += 1
                do throws(any Swift.Error) {
                    if try !Self.meets(pair[1], template: template, variables: variables) {
                        differing.append("\(name): \(template)")
                    }
                } catch {
                    differing.append("\(name): \(template): \(error)")
                }
            }
        }
        #expect(differing == [])
        #expect(run == count)
    }
}
