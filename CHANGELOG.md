## Unreleased

- Citation draws: an inline source marker that opens a 280px source card
  (favicon and source, title, snippet, an "Open source" link) on hover or
  click, kept on screen near its edges.
- Avatar, AvatarGroup, DataTable and RadialProgress draw. Their colours,
  card surface and radius follow the theme, including a Material colour
  scheme. 81 of the catalog's 121 components render; the other 40 validate
  and draw nothing yet.

## 0.2.2

- The playground's maps (pins, the route, the header badge and chips),
  EventCard, ProfileCard, ReceiptCard and RecipeCard, Quote and
  LocationCard's Directions take a host's accent: the playground's accent
  tone (`A2uiTone.accent`), which `A2uiKitTheme.fromColorScheme` sets to the
  scheme's primary, with its on-primary on filled pins and buttons. With the
  playground's own accent, every one keeps CopilotKit's colour, as before.
- A shorter package description (pub.dev shows 60 to 180 characters).

## 0.2.1

- LinkCard draws: favicon and domain, title, description and thumbnail. A
  click opens the page, or sends `onClick` when that is bound. 76 of the
  catalog's 121 components render; the other 45 validate and draw nothing
  yet.
- WeatherCard, ProfileCard, ReceiptCard, EventCard, StockTicker and
  RecipeCard draw.
- MapView, RouteMap, LocationCard and PlaceList draw on `flutter_map` with
  the playground's MapLibre styles (CARTO Voyager / Dark Matter, OpenFreeMap
  Liberty).
- A map or domain card clips its content inside its border, so a map no
  longer paints over the border's corners; Timeline's current step has a
  round halo; clickable chips and EntityCards show the click cursor.
- The example app's gallery looks like the playground's (a2ui.open.bot).
- Markdown: `$$…$$` inside a sentence is inline maths, as Streamdown reads
  it: the words before and after it stay on its line, and a line holding a
  tall formula grows to hold it. It used to start a line of its own.
- Math: a display formula wider than its box scrolls sideways in any box
  that holds it, a Row and a centred Column included, where it was clipped
  at the box's edge, and shows a scrollbar under it while it is wider.
- Checked against CopilotKit and kept as it draws them: a Table's `caption`
  is for screen readers only; BarChart cuts a category label at 12
  characters (18 when horizontal) and writes its `unit` after the value
  with a space ("500 ₹").

## 0.2.0

- TagList, Quote, PulseIndicator, Carousel and CarouselItem draw. 65 of the
  catalog's 121 components render; the other 56 validate and draw nothing
  yet.
- Agenda, Timeline, ComparisonTable, Progress, Rating, EntityCard and
  FollowUp draw.
- `package:a2ui_kit/macros.dart` expands the FlightCard and WeatherReport
  macros into standard components (`a2uiKitMacros`), as the playground's
  server does. WeatherReport's `fetchWeather` calls Nominatim and
  Open-Meteo. The main import does not export it.
- Blueprint, the playground agent's stand-in while a component's props are
  still streaming, draws when `A2uiKitOptions.includeBlueprint` is set. It
  stays out of the exported catalog.

## 0.1.0

The first release: 53 of the catalog's 121 components draw, and the other 68
validate and draw nothing yet.

- The playground catalog (`a2uiKitCatalog`) and the standard catalog
  (`a2uiKitStandardCatalog`): all 121 components and 16 functions with
  CopilotKit's exported JSON Schemas, generated from `catalog.json`. Typed
  props views and enums for every component.
- The catalog documents for agents (`a2uiKitCatalogDocument`,
  `a2uiKitInferenceCatalogDocument`) and `a2uiKitCatalogPrompt`.
- Layout: Box, Column, Row, Grid, GridItem, Card, Flow, FlowItem, Section,
  Spacer and Divider, on a CSS flexbox and a CSS grid layout, so containers
  shrink, wrap, gap and stretch as they do in the browser.
- Text: Title, Heading, Text, Caption, Label, Bold, Italic, Underline,
  Strikethrough, Badge, Blockquote, Code, Markdown, Math (TeX typeset as
  KaTeX typesets it, inline and as display blocks, with environments,
  equation tags and KaTeX's error display) and Link. A Text's inline
  children continue its line.
- Data: Table, TableSection, TableRow and TableCell, laid out as Chromium
  lays out an HTML table (column sizing, spans, fixed layout, collapsed
  dividers, a sticky header) and read by screen readers as a table; List,
  ListItem, KeyValueList, Stat and StatGroup.
- Charts: the playground's LineChart, AreaChart, BarChart, PieChart,
  ScatterChart and Sparkline, and CopilotKit's standard Chart (bar, line,
  area, scatter, pie, donut), with tooltips and crosshairs for the pointer,
  a tap and the arrow keys, and a table of the data for screen readers.
- Forms: Form, TextField, Select, CheckBox, RadioGroup and Button, with
  write-back of input values, `checks`, Form validation and submission, and
  event arguments (`writableProps`, `eventArguments`).
- Media and notices: Image, Icon (Lucide, drawn from lucide-react's own icon
  nodes), Svg (paths, circles, rects, lines and text with a viewBox), Alert
  and Callout.
- All 16 functions, `calc` and `series` included; the formatters,
  `pluralize`, `and`, `or`, `not` and `formatString` are ports of
  CopilotKit's, with its test vectors.
- `A2uiOperationValidator` (operations CopilotKit refuses),
  `A2uiIdNormalizer` (component ids that are not identifiers) and
  `A2uiUserOwnedData` (what the user typed stays when the agent writes the
  same data again).
- The "Couldn’t display this part" fallback for invalid props, a component
  that throws, a cyclic reference and an unknown type.
- `A2uiKitTheme`: the playground's look and CopilotKit's library look, light
  and dark, with colour, radius, shadow and type tokens, and
  `A2uiKitTheme.fromColorScheme` for Material apps.
- `tool/check_upstream.dart` reports drift from the live playground catalog.
