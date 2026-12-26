public import Index

extension IETF.RFC.`6570` {

    public struct Error: Swift::Error, Hashable, Sendable {

        public let reason: Reason

        public let offset: Index<UInt8>

        public init(_ reason: Reason, at offset: Index<UInt8>) {
            self.reason = reason
            self.offset = offset
        }
    }
}

extension IETF.RFC.`6570`.Error: CustomStringConvertible {
    public var description: String {
        "Invalid URI template at offset \(offset): \(reason)"
    }
}
