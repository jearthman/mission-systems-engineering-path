# X Reader

A small SwiftUI iOS app that takes links to posts on X (formerly Twitter) and reads them aloud using `AVSpeechSynthesizer`. Built as a scaffold — not shipped to TestFlight.

## What it does

- Paste an X post link (`https://x.com/<user>/status/<id>`) and the app fetches the text via X's public syndication endpoint (no auth, no API key). This is the same endpoint Vercel's `react-tweet` uses.
- Or paste raw article text directly (with an optional title) — useful for X Articles, which aren't publicly readable.
- Articles are saved to a local library so you can re-listen.
- TTS controls: play / pause / skip 15s / playback rate / pitch / voice picker. Background audio is enabled so playback continues when the screen locks.
- The currently-spoken word is highlighted in the reader.

## What it doesn't do (yet)

- No X API integration for protected/long-form content. X Articles (`/i/article/`) require login — the app surfaces a friendly message pointing you at "Paste Text" instead.
- No Share Extension. The Add sheet auto-fills from the clipboard, which gets most of the way there. Adding a share extension target would require an App Group + a small `UIViewController` subclass.
- No iCloud sync of the library. Stored in the app's Documents directory as `library.json`.
- No icon — uses a 1024×1024 placeholder slot. Drop a PNG into `XReader/Assets.xcassets/AppIcon.appiconset/` to fix.

## Build it

You need a Mac with Xcode 15+ (iOS 17 SDK).

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) (one-time):

   ```
   brew install xcodegen
   ```

2. Generate the Xcode project from `project.yml`:

   ```
   cd ios-x-reader
   xcodegen generate
   ```

3. Open `XReader.xcodeproj` in Xcode, set your development team under Signing & Capabilities, and run on a simulator or device.

If you'd rather skip XcodeGen, just create a new SwiftUI App project in Xcode named `XReader` and drag the files in `XReader/` into it.

## Layout

```
XReader/
  XReaderApp.swift          @main entry; sets up AVAudioSession for background playback
  ContentView.swift         Top-level navigation
  Info.plist
  Models/
    Article.swift           Codable model persisted to library.json
  Services/
    ArticleFetcher.swift    URL → Article via the syndication endpoint
    SpeechManager.swift     AVSpeechSynthesizer wrapper, observable
    LibraryStore.swift      JSON-on-disk persistence
  Views/
    LibraryView.swift       List of saved articles
    AddArticleSheet.swift   Paste-a-link / paste-text form
    ReaderView.swift        Playback UI with highlighted text
  Assets.xcassets/
```

## Notes on the syndication endpoint

`https://cdn.syndication.twimg.com/tweet-result?id=<id>&lang=en&token=<token>`

The `token` is derived from the tweet id by:

```
((id / 1e15) * π).toString(36).replace(/(0+|\.)/g, '')
```

Ported to Swift in `ArticleFetcher.syndicationToken(forTweetId:)`. This endpoint is not officially documented and could change or be locked down without notice — if that happens, fall back to Paste Text.

## License

No license file included; treat as a starting point you own.
