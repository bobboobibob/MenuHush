# Contributing

The AppKit and SwiftUI application lives in `App/`. The Swift package in `Packages/MenuHushCore/` handles preference data, backups and grouping. It has no UI or third-party dependencies.

Use Xcode 26.3 or later with the macOS 26 SDK or later, and install XcodeGen. Edit `project.yml` to change the project. The build script regenerates the Xcode project.

```sh
swift test --package-path Packages/MenuHushCore -j 2
./scripts/build.sh Release
codesign --verify --deep --strict build/Build/Products/Release/MenuHush.app
```

The default build uses an ad-hoc signature. For a stable development signature, copy `LocalSigning.xcconfig.example` to `LocalSigning.xcconfig` and enter your team ID. Both build and install scripts read this local file.

Tests use synthetic fixtures. To opt into the additional read-only parse and round-trip test, point `MENUHUSH_REAL_SAMPLE` at a local copy of your own backup. Keep that file private.

Before submitting a pull request, run the commands above, describe the affected behavior, and mention which macOS version you tested. For UI changes, check light and dark appearances and supply screenshots using synthetic app data. Keep both READMEs in sync when changing a documented interaction.
