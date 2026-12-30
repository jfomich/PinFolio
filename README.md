# PinFolio

An iOS app for enamel pin collectors. Snap a photo of a pin, and PinFolio cuts it out into a die-cut sticker and files it in a paged binder. Pins you're still looking for go on a hunt list until you find them.

> **Status:** a personal project, built in August 2026. No tests yet, and no App Store release.

## What it does

- **Photo to sticker.** Take a photo or pick one from your library. Vision lifts the pin out of the background, and Core Image adds a white die-cut border. If Vision can't find a subject, the photo becomes a rounded patch instead, so adding a pin never dead-ends.
- **Binder.** Collected pins sit nine to a page in a swipeable binder, each with a slight hand-placed tilt. A rearrange mode swaps two pins by tapping them.
- **Collection details.** Name, maker, where you got it, rarity (Common, Limited, 1 of 1), notes, and the dates it was added and collected.
- **Hunt list.** Track pins you want, with an optional reference photo. When you find one, you snap it and it moves into the binder with a small celebration.
- **Sharing.** Share a single pin card or a whole binder page as an image.

## How it's built

SwiftUI, SwiftData, Observation, Vision and Core Image. No third-party packages.

| File | What's in it |
|---|---|
| [`Services/StickerMaker.swift`](Services/StickerMaker.swift) | The sticker pipeline: normalize and downscale the photo, run `VNGenerateForegroundInstanceMaskRequest`, then grow the cutout's alpha with `morphologyMaximum`, paint it white and composite the cutout back on top. Runs in a detached task off the main thread. |
| [`Models/Pin.swift`](Models/Pin.swift) | The SwiftData model. Sticker and reference images use `.externalStorage` so large blobs stay out of the main store. Rarity is stored as a raw string behind a typed property. |
| [`Views/BinderView.swift`](Views/BinderView.swift) | Paging (`TabView` with `.page` style), the tap-to-swap reorder on `sortIndex`, and rendering a page to an image with `ImageRenderer`. |
| [`Views/AddPinFlowView.swift`](Views/AddPinFlowView.swift) | One flow for both adding a new pin and completing a hunt: capture, cut out, fill in details, save, then trigger the celebration. |
| [`Views/ShareCards.swift`](Views/ShareCards.swift) | Fixed-size views that are rendered offscreen for sharing. |
| [`Views/Representables.swift`](Views/Representables.swift) | Small UIKit bridges for the camera (`UIImagePickerController`) and the share sheet. |

## Requirements and running it

- Xcode with an iOS SDK that includes SwiftData (iOS 17 or later). The code relies on iOS 17 APIs: SwiftData, `@Observable`, `sensoryFeedback` and Vision's foreground instance mask.
- Open `PinFolio App.xcodeproj`, choose the **PinFolio App** scheme, and run.
- The cutout uses Vision's foreground mask, so try it on a real iPhone. The camera button only appears on a device; in the Simulator, use the photo library.
- To run on your own phone, set your own team under **Signing & Capabilities**, and change the bundle identifier if Xcode asks.
