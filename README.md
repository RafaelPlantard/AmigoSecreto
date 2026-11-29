# Amigo Secreto

A warm, family-friendly iOS app to draw the gift exchange order at Christmas. One person holds the phone, everyone watches, and each tap reveals whose turn is next.

- SwiftUI + SwiftData (everything is saved: groups, names, draw progress)
- iOS 18+, built with Xcode 27 / Swift 6 (strict concurrency)
- Portuguese (Brazil) and English
- Fast name entry (Return adds the next name, paste a list), undo, restart, share the final order
- Accessible: Dynamic Type, VoiceOver announcements, Reduce Motion, dark mode

## Develop

```bash
brew install xcodegen
xcodegen generate        # project.yml -> AmigoSecreto.xcodeproj (the generated project is committed too)
open AmigoSecreto.xcodeproj
```

Launch arguments for testing: `-seedSampleData` (sample groups on an empty store), `-inMemoryStore`.

Tests: `xcodebuild test -project AmigoSecreto.xcodeproj -scheme AmigoSecreto -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max'`

Design notes: [docs/DESIGN.md](docs/DESIGN.md). App icon: generated with Codex image generation (Santa hat on a gift), see docs/DESIGN.md.

## Security

This repository is public. No signing keys, certificates, profiles or App Store Connect keys are ever committed; they live only in CI secrets and a local, gitignored `fastlane/.env`.

## Contributing

`main` keeps a linear history: pull requests merge with **Rebase and merge** only (merge commits and squash are disabled, and a ruleset requires linear history). Update your branch with `git pull --rebase`.
