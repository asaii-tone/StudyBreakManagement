// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StudyBreakCore",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [.library(name: "StudyBreakCore", targets: ["StudyBreakCore"])],
    targets: [
        .target(name: "StudyBreakCore",
                path: "StudyBreakManagement/StudyBreakManagement/Core"),
        .testTarget(name: "StudyBreakCoreTests", dependencies: ["StudyBreakCore"],
                    path: "Tests/StudyBreakCoreTests")
    ]
)
