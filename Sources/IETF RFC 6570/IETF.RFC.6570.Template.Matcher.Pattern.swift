import IETF_RFC_3986

extension IETF.RFC.`6570`.Template.Matcher {

    struct Pattern: Sendable {
        private(set) var variables: [Variable] = []
        private var positions: [Position] = [Position(bytes: .init(ascii: ""), role: .text)]
        private var final: Set<Int> = []

        init(_ components: [IETF.RFC.`6570`.Template.Component]) {
            var whole = Fragment(first: [], last: [0], isOptional: false)
            for component in components {
                switch component {
                case .literal(let literal):
                    append(text(IETF.RFC.`6570`.Template.percentEncode(literal, allowReserved: true)), to: &whole)

                case .expression(let expression):
                    append(self.expression(expression), to: &whole)
                }
            }
            final = Set(whole.last)
        }
    }
}

extension IETF.RFC.`6570`.Template.Matcher.Pattern {

    private mutating func position(_ bytes: IETF.RFC.`3986`.ByteSet, _ role: Position.Role) -> Int {
        let index = positions.count
        positions.append(Position(bytes: bytes, role: role))
        return index
    }

    private func position(at index: Int) -> Position { positions[index] }

    private mutating func link(_ ones: [Int], to others: [Int]) {
        for one in ones { positions[one].next += others }
    }

    private mutating func append(_ fragment: Fragment, to whole: inout Fragment) {
        link(whole.last, to: fragment.first)
        if whole.isOptional { whole.first += fragment.first }
        whole.last = fragment.last + (fragment.isOptional ? whole.last : [])
        whole.isOptional = whole.isOptional && fragment.isOptional
    }

    private mutating func text(_ text: String, role: Position.Role = .text) -> Fragment {
        var whole = Fragment(first: [], last: [], isOptional: true)
        for byte in text.utf8 {
            let position = position(.init(ascii: String(Unicode.Scalar(byte))), role)
            append(Fragment(first: [position], last: [position], isOptional: false), to: &whole)
        }
        return whole
    }

    private mutating func value(of variable: Int, allowReserved: Bool) -> Fragment {
        let unreserved = IETF.RFC.`3986`.ByteSet.unreserved
        let hexadecimal = IETF.RFC.`3986`.ByteSet(ascii: "0123456789ABCDEFabcdef")
        let plain = position(allowReserved ? unreserved.union(.reserved) : unreserved, .value(variable))
        let percent = position(.init(ascii: "%"), .value(variable))
        let high = position(hexadecimal, .value(variable))
        let low = position(hexadecimal, .value(variable))
        link([plain, low], to: [plain, percent])
        link([percent], to: [high])
        link([high], to: [low])
        return Fragment(first: [plain, percent], last: [plain, low], isOptional: true)
    }

    private mutating func expression(_ expression: IETF.RFC.`6570`.Template.Expression) -> Fragment {
        expression.op.named ? named(expression) : unnamed(expression)
    }

    private mutating func unnamed(_ expression: IETF.RFC.`6570`.Template.Expression) -> Fragment {
        let op = expression.op
        let start = variables.count
        for varspec in expression.varspecs {
            variables.append(
                .init(
                    name: varspec.name,
                    allowReserved: op.allowReserved,
                    isBare: op.prefix.isEmpty && expression.varspecs.count == 1
                )
            )
        }
        let range = variables.indices.dropFirst(start)

        var whole = text(op.prefix, role: .opening(range))
        for variable in range {
            if variable > range.lowerBound {
                append(text(op.separator, role: .opening(range)), to: &whole)
            }
            append(value(of: variable, allowReserved: op.allowReserved), to: &whole)
        }
        whole.isOptional = true
        return whole
    }

    private mutating func named(_ expression: IETF.RFC.`6570`.Template.Expression) -> Fragment {
        let op = expression.op
        var whole = Fragment(first: [], last: [], isOptional: true)
        for varspec in expression.varspecs {
            let variable = variables.count
            variables.append(.init(name: varspec.name, allowReserved: op.allowReserved, isBare: false))
            let opening = Position.Role.opening(variables.indices.dropFirst(variable))
            let leading = text(op.prefix, role: opening)
            let following = text(op.separator, role: opening)
            link(whole.last, to: following.first)

            var pair = Fragment(first: leading.first, last: leading.last + following.last, isOptional: false)
            append(text(varspec.name), to: &pair)
            var assignment = text("=")
            var value = value(of: variable, allowReserved: op.allowReserved)
            value.isOptional = op != .parameter
            append(value, to: &assignment)
            assignment.isOptional = op == .parameter
            append(assignment, to: &pair)

            whole.first += pair.first
            whole.last += pair.last
        }
        return whole
    }
}

extension IETF.RFC.`6570`.Template.Matcher.Pattern {

    var isAmbiguous: Bool {
        var seen: Set<Pair> = []
        var open: [Pair] = []

        func visit(_ ones: [Int], _ others: [Int]) {
            for one in ones {
                for other in others where one != other && share(one, other) {
                    let pair = Pair(one, other)
                    if seen.insert(pair).inserted { open.append(pair) }
                }
            }
        }

        for position in positions { visit(position.next, position.next) }
        while let pair = open.popLast() {
            if final.contains(pair.low), final.contains(pair.high) { return true }
            let low = position(at: pair.low).next
            let high = position(at: pair.high).next
            if !Set(low).isDisjoint(with: high) { return true }
            visit(low, high)
        }
        return false
    }

    private func share(_ one: Int, _ other: Int) -> Bool {
        let bytes = position(at: one).bytes
        return bytes.subtracting(position(at: other).bytes) != bytes
    }
}

extension IETF.RFC.`6570`.Template.Matcher.Pattern {

    func texts(in uri: String.UTF8View) -> [[UInt8]?]? {
        var steps: [(position: Int, previous: Int)] = [(position: 0, previous: 0)]
        steps.reserveCapacity(uri.count + 1)
        var reached = steps.indices

        func read(_ step: Int) -> (position: Int, previous: Int) { steps[step] }

        for byte in uri {
            let start = steps.count
            for step in reached {
                for next in position(at: read(step).position).next
                where position(at: next).bytes.contains(byte) {
                    steps.append((position: next, previous: step))
                }
            }
            reached = steps.indices.dropFirst(start)
            if reached.isEmpty { return nil }
        }

        guard var step = reached.first(where: { final.contains(read($0).position) }) else { return nil }
        var path: [Int] = []
        while step != 0 {
            let (position, previous) = read(step)
            path.append(position)
            step = previous
        }

        var texts = [[UInt8]?](repeating: nil, count: variables.count)
        for (index, byte) in zip(path.reversed(), uri) {
            switch position(at: index).role {
            case .text:
                break

            case .opening(let range):
                for variable in range { extend(&texts, variable, by: EmptyCollection()) }

            case .value(let variable):
                extend(&texts, variable, by: CollectionOfOne(byte))
            }
        }
        return texts
    }

    private func extend(_ texts: inout [[UInt8]?], _ variable: Int, by bytes: some Swift.Collection<UInt8>) {
        Self.append(bytes, to: &texts[variable])
    }

    private static func append(_ bytes: some Swift.Collection<UInt8>, to text: inout [UInt8]?) {
        if text == nil { text = [] }
        text?.append(contentsOf: bytes)
    }
}
