import IETF_RFC_3986

extension IETF.RFC.`6570`.Template.Matcher {

    struct Pattern: Sendable {
        private(set) var variables: [Variable] = []
        private var positions: [Position] = [Position(bytes: .init(ascii: ""), role: .text)]
        private var next: [[Int]] = [[]]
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
        next.append([])
        return index
    }

    private mutating func append(_ fragment: Fragment, to whole: inout Fragment) {
        for position in whole.last { next[position] += fragment.first }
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

    private mutating func value(of variable: Int) -> Fragment {
        let unreserved = IETF.RFC.`3986`.ByteSet.unreserved
        let hexadecimal = IETF.RFC.`3986`.ByteSet(ascii: "0123456789ABCDEFabcdef")
        let plain = position(
            variables[variable].allowReserved ? unreserved.union(.reserved) : unreserved,
            .value(variable)
        )
        let percent = position(.init(ascii: "%"), .value(variable))
        let high = position(hexadecimal, .value(variable))
        let low = position(hexadecimal, .value(variable))
        next[plain] = [plain, percent]
        next[percent] = [high]
        next[high] = [low]
        next[low] = [plain, percent]
        return Fragment(first: [plain, percent], last: [plain, low], isOptional: true)
    }

    private mutating func expression(_ expression: IETF.RFC.`6570`.Template.Expression) -> Fragment {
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
        return op.named
            ? named(op, start..<variables.count)
            : unnamed(op, start..<variables.count)
    }

    private mutating func unnamed(_ op: IETF.RFC.`6570`.Operator, _ range: Range<Int>) -> Fragment {
        var whole = text(op.prefix, role: .opening(range))
        for variable in range {
            if variable > range.lowerBound {
                append(text(op.separator, role: .opening(range)), to: &whole)
            }
            append(value(of: variable), to: &whole)
        }
        whole.isOptional = true
        return whole
    }

    private mutating func named(_ op: IETF.RFC.`6570`.Operator, _ range: Range<Int>) -> Fragment {
        var whole = Fragment(first: [], last: [], isOptional: true)
        for variable in range {
            let opening = Position.Role.opening(variable..<(variable + 1))
            let leading = text(op.prefix, role: opening)
            let following = text(op.separator, role: opening)
            for position in whole.last { next[position] += following.first }

            var pair = Fragment(first: leading.first, last: leading.last + following.last, isOptional: false)
            append(text(variables[variable].name), to: &pair)
            var assignment = text("=")
            var value = value(of: variable)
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

        for successors in next { visit(successors, successors) }
        while let pair = open.popLast() {
            if final.contains(pair.low), final.contains(pair.high) { return true }
            if !Set(next[pair.low]).isDisjoint(with: next[pair.high]) { return true }
            visit(next[pair.low], next[pair.high])
        }
        return false
    }

    private func share(_ one: Int, _ other: Int) -> Bool {
        let bytes = positions[one].bytes
        return bytes.subtracting(positions[other].bytes) != bytes
    }
}

extension IETF.RFC.`6570`.Template.Matcher.Pattern {

    func texts(in uri: String.UTF8View) -> [[UInt8]?]? {
        var steps: [(position: Int, previous: Int)] = [(position: 0, previous: 0)]
        steps.reserveCapacity(uri.count + 1)
        var reached = 0..<1
        var visited = [Int](repeating: -1, count: positions.count)

        for (offset, byte) in uri.enumerated() {
            let start = steps.count
            for step in reached {
                for position in next[steps[step].position]
                where visited[position] != offset && positions[position].bytes.contains(byte) {
                    visited[position] = offset
                    steps.append((position: position, previous: step))
                }
            }
            reached = start..<steps.count
            if reached.isEmpty { return nil }
        }

        guard var step = reached.first(where: { final.contains(steps[$0].position) }) else { return nil }
        var path: [Int] = []
        while step != 0 {
            path.append(steps[step].position)
            step = steps[step].previous
        }

        var texts = [[UInt8]?](repeating: nil, count: variables.count)
        for (position, byte) in zip(path.reversed(), uri) {
            switch positions[position].role {
            case .text:
                break

            case .opening(let range):
                for variable in range where texts[variable] == nil { texts[variable] = [] }

            case .value(let variable):
                if texts[variable] == nil { texts[variable] = [] }
                texts[variable]?.append(byte)
            }
        }
        return texts
    }
}
