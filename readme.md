# January 21 Countdown

A small Swift desktop clock for macOS 13 or later. It counts down to January 21, 2027 at 11:59 PM Pacific (January 22 at 07:59 UTC), even if you travel. It stays at zero afterward.

Open **January 21 Countdown.app**. The clock appears at the top center of the primary desktop by default and lets clicks pass through. Use the hourglass in the menu bar to change positions, toggle **Open at Login**, or quit. If you move the app, choose its permanent location before enabling login launch.

The countdown follows macOS Light and Dark appearances. Choose **System Settings → Appearance → Auto** to follow the Night Shift schedule. Night Shift alone changes the display warmth without overriding a fixed appearance.

## Build

With Xcode or the Command Line Tools installed, run the following in this folder. Quit any running copy before rebuilding.

```sh
./build.sh
open "January 21 Countdown.app"
```

The build is locally signed for this Mac. To run the time calculations through their boundary tests after building, use

```sh
swiftc -module-cache-path .build/cache Countdown.swift CountdownTests.swift -o .build/tests
.build/tests
```

## Revenue

Click **+** or choose **Add Revenue…** in the hourglass menu. The date defaults to today. Enter an optional note and a positive USD amount, then click **Add** or press Return. Clicking outside the dropdown or pressing Escape dismisses the form without saving.

The entry row stays at the top. Up to four past entries are shown below it, newest date first. Scroll vertically for more and hover over a shortened note to see its full text.

The bar fills at $100,000. The total includes all saved records, including amounts above the goal. The app stores dates, notes and integer cents locally in `~/Library/Application Support/January 21 Countdown/revenue.json`. Only the plus button captures desktop clicks.

```sh
swiftc -module-cache-path .build/cache Revenue.swift RevenueTests.swift -o .build/revenue-tests
.build/revenue-tests
```
