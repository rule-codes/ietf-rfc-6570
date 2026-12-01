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
        .library(name: "RFC 6570", targets: ["RFC 6570"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/dictionary",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/dictionary-ordered",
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
        .package(
            url: "https://github.com/rule-codes/buffer-linear",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ownership-shared",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
    ],
    targets: [
        .target(
            name: "RFC 6570",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Dictionary", package: "dictionary"),
                .product(
                    name: "Dictionary Ordered",
                    package: "dictionary-ordered"
                ),
                .product(name: "Hash Indexed Primitive", package: "hash-table"),
                .product(
                    name: "Buffer Linear Primitive",
                    package: "buffer-linear"
                ),
                .product(
                    name: "Ownership Shared Primitive",
                    package: "ownership-shared"
                ),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "RFC 3986", package: "ietf-rfc-3986"),
            ]
        ),
        .testTarget(
            name: "RFC 6570 Tests",
            dependencies: [
                .target(name: "RFC 6570")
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
