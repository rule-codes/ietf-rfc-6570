#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_6570
    import Testing

    extension Allocations {
        static let entries = ["a": "a"]

        @Test
        func `IETF.RFC.6570.Template.init(_:) keeps one array of components`() {
            Self.record("IETF.RFC.`6570`.Template.init(_:)", expected: 1) {
                do throws(IETF.RFC.`6570`.Error) {
                    Benchmark.consume(try IETF.RFC.`6570`.Template("a"))
                } catch {}
            }
        }

        @Test
        func `IETF.RFC.6570.Template.init(rawValue:) keeps one array of components`() {
            Self.record("IETF.RFC.`6570`.Template.init(rawValue:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`6570`.Template(rawValue: "a"))
            }
        }

        @Test
        func `IETF.RFC.6570.Variable.init(dictionary:) sorts the entries into a shared ordered dictionary`() {
            Self.record("IETF.RFC.`6570`.Variable.init(dictionary:)", expected: 8) {
                Benchmark.consume(IETF.RFC.`6570`.Variable(dictionary: Self.entries))
            }
        }

        @Test
        func `IETF.RFC.6570.Variable.dictionary(_:) sorts the entries into a shared ordered dictionary`() {
            Self.record("IETF.RFC.`6570`.Variable.dictionary(_:)", expected: 8) {
                Benchmark.consume(IETF.RFC.`6570`.Variable.dictionary(Self.entries))
            }
        }

        @Test
        func `IETF.RFC.6570.Variable.init(dictionaryLiteral:) builds a shared ordered dictionary`() {
            Self.record("IETF.RFC.`6570`.Variable.init(dictionaryLiteral:)", expected: 7) {
                Benchmark.consume(IETF.RFC.`6570`.Variable(dictionaryLiteral: ("a", "a")))
            }
        }
    }
#endif
