// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ietf-rfc-6570",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "IETF RFC 6570", targets: ["IETF RFC 6570"]),
        .library(
            name: "IETF RFC 6570 Standard Library Integration",
            targets: ["IETF RFC 6570 Standard Library Integration"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/dictionary",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ascii",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/hash-table",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear", "Sharing"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3987", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 6570",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Index", package: "index"),
                .product(name: "Dictionary", package: "dictionary"),
                .product(name: "Dictionary Ordered", package: "dictionary"),
                .product(name: "Hash Table Indexed", package: "hash-table"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Buffer Sharing", package: "buffer"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 3987", package: "ietf-rfc-3987"),
            ]
        ),
        .target(
            name: "IETF RFC 6570 Standard Library Integration",
            dependencies: [
                .target(name: "IETF RFC 6570")
            ]
        ),
        .testTarget(
            name: "IETF RFC 6570 Standard Library Integration Tests",
            dependencies: [
                .target(name: "IETF RFC 6570"),
                .target(name: "IETF RFC 6570 Standard Library Integration"),
            ]
        ),
        .testTarget(
            name: "IETF RFC 6570 Tests",
            dependencies: [
                .target(name: "IETF RFC 6570"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "Random", package: "random"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
