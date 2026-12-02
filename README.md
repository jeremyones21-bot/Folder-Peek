# Folder Peek

A macOS Quick Look extension that previews the contents of folders and zip archives. Select a folder or a .zip in Finder, press **Space** (or **Cmd+Y**), and see what is inside without opening it.

Built August 2026, open-sourced December 2026.

## Features

- Quick Look previews for folders and zip archives
- List or grid layout
- Optional hidden files, file extensions, summary line, and path bar
- Small, regular, or large icons, with optional thumbnails for folders
- Adjustable folder depth for list previews
- Zip contents are read straight from the archive's central directory, so nothing is unpacked

## Download

Download [Folder-Peek-1.0.dmg](https://github.com/jeremyones21-bot/Folder-Peek/releases/latest/download/Folder-Peek-1.0.dmg), open it, and drag the app to Applications. It is signed with a Developer ID and notarized by Apple.

## Requirements

- macOS 13 or later
- Xcode command line tools (`xcode-select --install`) to build

## Build and install

```sh
git clone https://github.com/jeremyones21-bot/Folder-Peek.git
cd Folder-Peek
./build.sh
```

`build.sh` compiles the host app and the Quick Look extension with `swiftc`, assembles both bundles, and signs them ad-hoc by default. To sign with your own identity:

```sh
SIGN_ID="Apple Development: Your Name (TEAMID)" ./build.sh
```

Then move `build/FolderPeek.app` to `/Applications`, open it once, and enable the extension in System Settings under Login Items & Extensions. The app's window walks you through this and holds the preferences.

## Project layout

- `Sources/App`: the host app (setup instructions and preferences UI)
- `Sources/QL`: the Quick Look extension, folder reader, and zip reader
- `Sources/Shared`: settings shared by both targets
- `tools/makeicon.py`: generates the app icon (original artwork, needs Python with Pillow)

## License

MIT. See [LICENSE](LICENSE).
