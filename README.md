# MLTNumberScrollAnimatedView

A UIKit view for rolling the digits in a string. Pass a formatted amount (including
currency symbols, grouping separators, and decimals) directly. Decimal digits
roll independently; other characters are displayed in input order.

## Installation

Requires iOS 12+ and Xcode 14+ (Swift tools 5.7). There are no external dependencies.

In Xcode, choose **File → Add Package Dependencies…** and enter:

```text
https://github.com/4dmoonlight/MLTNumberScrollAnimatedView.git
```

Select the `MLTNumberScrollAnimatedView` product for your app target. For a
checkout without an SPM version tag, choose the desired branch or commit. If
migrating from CocoaPods, remove this pod from your Podfile before linking the
Swift package. Your import and calls do not change.

## Usage

```swift
import MLTNumberScrollAnimatedView

let amount = MLTNumberScrollAnimatedView(
    font: .monospacedDigitSystemFont(ofSize: 32, weight: .semibold),
    textColor: .black
)
amount.setValue("¥1,234.56", animated: false)
amount.setValue("¥1,249.00")
```

The view supplies an intrinsic content size for Auto Layout. Call
`setValue` on the main thread. Initial values, clears, off-window updates, and
updates with Reduce Motion enabled apply immediately. An unchanged value is a
no-op; a newer value cancels an in-flight update's completion.

Each digit uses a clipped Core Animation layer and a cached digit-strip image
shared by its numeral set. Changing digits animate the strip's position without
per-frame text layout or drawing; unchanged slots are reused. VoiceOver reads
the current string as one element.

## Example and tests

Open `Example/MLTNumberScrollAnimatedView.xcodeproj` and run the Example
scheme. It consumes the local Swift package directly.

Run the package's tests on an iOS simulator from Xcode, or with:

```sh
xcodebuild test -scheme MLTNumberScrollAnimatedView \
  -destination 'platform=iOS Simulator,name=<installed simulator>'
```

## License

MIT. See [LICENSE](LICENSE).
