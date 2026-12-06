# Performance notes

> **Status: method only. No measurements yet.** The numbers below are
> placeholders to fill in from a real DevTools session. Do not quote any
> figure from this file until it is measured on a device.

## What to measure and why

| Screen | Risk | Measure |
|--------|------|---------|
| Message board list | Many tiles, rebuilt after every post | Frame times while scrolling 50+ messages; rebuild counts |
| History list | Hive reads on open | Time from open to first frame with 200 records; memory |
| Home | Several blocs, refreshes balances | Frames during pull-to-refresh |

## How (Flutter DevTools, **profile mode on a real device**)

```bash
cd apps/mobile
flutter run --profile --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.json
```

Never measure in debug mode: it is slow on purpose. Open DevTools from the
printed URL.

1. **Performance tab** -> scroll the list -> look at the frame chart. Frames
   over 16 ms (60 Hz) are jank; note the worst and the share of janky frames.
2. **Widget rebuild counts** (Performance -> "Track widget builds") while
   posting a message: does the whole list rebuild, or only the new tile?
3. **Memory tab** -> open History with a large cache, take a snapshot, then
   leave the screen and force a GC: does memory come back down?
4. **CPU profiler** for any frame over 32 ms: what is on top?

To seed History with many records for the test, send/post repeatedly on
Sepolia, or temporarily insert fake records in debug code (do not commit it).

## Results (fill in)

| Date | Device | Screen | Avg frame (ms) | Worst frame (ms) | Janky frames | Notes |
|------|--------|--------|----------------|------------------|--------------|-------|
| | | Board, 50 messages | | | | |
| | | History, 200 records | | | | |

## Findings and fixes (fill in)

- _(e.g. "Board rebuilt all tiles on each post -> added `ValueKey(id)`")_

## Design choices that already help

- `BlocSelector`/`context.select` where only one field matters.
- Lists are built lazily (`ListView` builders), never as a column of all tiles.
- The board loads a bounded page of messages, not the whole chain history.
- Hive reads are plain maps, no codegen or heavy deserialization.
- Network and polling work is async on the main isolate; nothing CPU-heavy
  runs there (no key derivation: the app holds no keys).
