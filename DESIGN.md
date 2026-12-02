# MotoLink · Instrument identity

MotoLink is a motorcycle telemetry display. Design for a quick glance in changing light: the reading comes first, the unit second, and the connection state third. The brand should feel like lettering on a gauge housing, not a racing sponsorship.

## Split Trace

Two forward-cut traces form an **M** and a lower **L**. The narrow channel between them is deliberate: linked devices, distinct signals. The ivory trace is the chassis; teal is the live leg. Do not bridge the gap, add a permanent outline to the mark, add a dial or apply glow. The master is [the editable MotoLink SVG](Branding/MotoLink.svg). Both traces are original polygons, not a font or a manufacturer emblem.

The master uses a 100-unit square; the traces occupy x=16…84, y=35…65. Retain that space in square artwork. Ship opaque, unmasked artwork to iOS. Android adaptive artwork scales the traces to 80% about the center so that launcher cropping never clips the terminals; pre-adaptive launchers get separate rounded-square and circular rasters. Never stretch the symbol to fill a circle.

## Palette and hierarchy

| Role | sRGB | Rule |
|---|---|---|
| Graphite | `#151D20` | Icon ground, launch canvas and primary dark instrument surface |
| Ceramic | `#EFF4F1` | Wordmark, primary readings and essential labels on graphite |
| Instrument teal | `#48DCC6` | Live signal, selected trace or connection confirmation on graphite |
| Mist | `#ADBCBD` | Units, timestamps and secondary labels on graphite |

Keep teal scarce. Use words and symbols as well as color: a disconnected receiver reads “Disconnected”, not just a gray dot. Missing telemetry reads “—”, never zero. Keep fault/warning colors distinct from the brand accent. Target at least 4.5:1 contrast for labels; no teal text on white. Leave destructive actions to the native destructive treatment.

## Instruments and type

Use SF on iOS and Roboto/system on Android. For a telemetry row, align the decimal column with tabular numerals, keep the unit beside its value, and allow the label to wrap before shrinking the number. Use one emphasized value per group, with plain dividers instead of nested panels. Respect Dynamic Type/font scaling; never reposition the reading when a digit changes. Reserve uppercase for short unit or channel identifiers. Write “MotoLink” exactly, never faux italic or letter-spaced.

## Launch and motion

Graphite is continuous from the iOS launch surface into the scene overlay. A brief, temporary contour in the existing ceramic and teal colors draws the two traces (0–300 ms), then the unchanged solid artwork fades in (220–460 ms). The native semibold wordmark fades in (380–620 ms), and the entire overlay fades out (880–1100 ms). Reduce Motion shows the static lockup and a short fade. The overlay is decorative, non-key and noninteractive: no audio, countdown, spinner, synthetic telemetry or minimum network wait.

## Review lens

Review the icon at 48 px and in a circular mask. Inspect launch on light and dark system appearances, with Reduce Motion and increased text size. In telemetry layouts, verify the unknown, offline and fault states before polishing the connected state.

[Impeccable](https://github.com/pbakaus/impeccable) informed the critique approach: keep a recognizable silhouette and remove decorative defaults. [Awesome DESIGN.md](https://github.com/VoltAgent/awesome-design-md) informed this document’s role/token/usage structure. Neither project supplied artwork, fonts or runtime dependencies.
