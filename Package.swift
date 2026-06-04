// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MeetingMinutes",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MeetingMinutes", targets: ["MeetingMinutes"])
    ],
    targets: [
        .executableTarget(
            name: "MeetingMinutes",
            path: "Sources/MeetingMinutes",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
