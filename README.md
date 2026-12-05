# G-Force

Swing your phone and see how many G's you can pull. It reads the motion sensor 100 times a second, shows you the live number, and keeps score.

## What you get

- **Live meter**: total G the phone feels right now. Sitting still reads 1.00 G, because gravity counts.
- **Session peak and all-time record**: your record buzzes when you beat it, and it sticks around after you close the app.
- **5-second challenge**: 3-second countdown, then 5 seconds to throw down your hardest swing. Your top 10 runs land on the leaderboard.
- **Ratings**: Couch Mode, Roller Coaster, F1 Corner, Fighter Pilot, Blackout. See how far up you can climb.

## Run it

1. Open `GForce.xcodeproj` in Xcode 16 or newer.
2. Pick your team under Signing & Capabilities.
3. Run it on a real iPhone. The simulator has no motion sensor, so you'll just see a "No motion sensor" screen there.

Heads up: iPhone accelerometers top out around 8 G on older models and 16 G on newer ones, so that's your ceiling. Hold on tight. A phone flying across the room doesn't count.

## Tests

```bash
xcodebuild test -project GForce.xcodeproj -scheme GForce -destination "id=$(xcrun simctl list devices available | grep -m1 'iPhone' | grep -oE '[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}')"
```
