# My Money App

A personal iPhone and Mac app (SwiftUI) for tracking subscriptions by hand: list, monthly and yearly totals, cost per card, a reminder on the 1st of every month, and a Face ID / passcode lock. Data stays on the device.

## Project layout
```
MyMoneyApp/        Swift source files
docs/              Privacy policy (publish it for the App Store)
CHANGELOG.md       What changed in each version
```

## Set up in Xcode (needs a Mac)
1. In Xcode: File > New > Project > Multiplatform > App. Name: `MyMoneyApp`. Save it inside this repo folder.
2. Set the minimum versions to iOS 16 and macOS 13 (project > General > Minimum Deployments).
3. Delete the Swift files Xcode generated (the App file and ContentView.swift).
4. Drag the files from the `MyMoneyApp/` source folder into the project. Tick "Copy items if needed" and both targets.
5. Select the target > Info tab > add the key **Privacy - Face ID Usage Description** with the text: `Unlock your subscriptions`.
6. Signing & Capabilities > choose your Apple ID team. For the Mac target, keep App Sandbox on.
7. iPhone: turn on Developer Mode (Settings > Privacy & Security), plug in, select the phone, press Run.

## Releasing a version
1. Update the version number in Xcode (target > General > Version; increase Build each upload).
2. Add notes to CHANGELOG.md.
3. Commit, then tag: `git tag v0.1.0 && git push origin --tags`.
4. App Store release needs the paid Apple Developer Program. Archive in Xcode (Product > Archive) and upload to TestFlight first.

## Rules for this repo
- Never commit signing files, certificates, or passwords (the .gitignore blocks the common ones).
- The "card" field holds a nickname or last 4 digits only.
