# MLTNumberScrollAnimatedView

A UIKit view for rolling the digits in a string. Pass a formatted amount (including
currency symbols, grouping separators, and decimals) directly. Decimal digits
roll independently; other characters are displayed in input order.

## Demo

![Digit carry from 99 to 100, a formatted yen amount, and Arabic-Indic digits rolling in the iOS simulator](docs/number-scroll-demo.gif)

## Installation

Requires iOS 12+ and Xcode 14+ (Swift tools 5.7). There are no external dependencies.

In Xcode, choose **File → Add Package Dependencies…** and enter:

```text
https://github.com/4dmoonlight/MLTNumberScrollAnimatedView.git
```

Choose a dependency version of `0.2.0` or later and select the
`MLTNumberScrollAnimatedView` product for your app target. Releases are published
as Swift Package Manager version tags on GitHub. If migrating from CocoaPods,
remove this pod from your Podfile before linking the Swift package. Keep your
existing import and calls.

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
scheme. The example targets iOS 15 and consumes the local Swift package directly.

Run the package's tests on an iOS simulator from Xcode, or with:

```sh
xcodebuild test -scheme MLTNumberScrollAnimatedView \
  -destination 'platform=iOS Simulator,name=<installed simulator>'
```

## License

MIT. See [LICENSE](LICENSE).
