// Sample and replay entries grouped and ordered like a2ui.open.bot/components.

import 'package:a2ui_kit_example/replays.dart';
import 'package:a2ui_kit_example/samples.dart';

/// One left-nav row: a component or replay, optionally without a preview.
class GalleryNavEntry {
  /// A nav row labelled [title].
  ///
  /// [sampleKey] is a [gallerySamples] key or `replay: …`. When null the
  /// row is shown greyed with "Not supported yet".
  const GalleryNavEntry(this.title, {this.sampleKey});

  /// Sidebar label (usually the component name).
  final String title;

  /// Gallery selection value when this entry has a preview.
  final String? sampleKey;

  /// Whether the gallery can open a preview for this entry.
  bool get supported => sampleKey != null;
}

/// One left-nav section: a [title] and the entries under it.
class GalleryNavGroup {
  /// A labelled group of [entries].
  const GalleryNavGroup(this.title, this.entries);

  /// Section label in the sidebar (e.g. `Domain`).
  final String title;

  /// Rows in official / gallery order.
  final List<GalleryNavEntry> entries;
}

/// Replay menu value for [name].
String galleryReplayEntry(String name) => 'replay: $name';

/// Whether [entry] is a recorded playground replay.
bool galleryIsReplay(String entry) => entry.startsWith('replay: ');

/// The replay asset name inside a [galleryReplayEntry] value.
String galleryReplayName(String entry) =>
    entry.substring(galleryReplayEntry('').length);

/// Gallery sample key for [component], or null when there is no preview.
String? _sampleFor(String component) {
  if (gallerySamples.containsKey(component)) return component;
  return null;
}

GalleryNavEntry _component(String name) =>
    GalleryNavEntry(name, sampleKey: _sampleFor(name));

/// Official a2ui.open.bot/components sidebar order, plus kit-only extras.
List<GalleryNavGroup> galleryNavGroups() {
  final groups = <GalleryNavGroup>[
    GalleryNavGroup('Macros', [
      _component('FlightCard'),
      _component('WeatherReport'),
      _component('ProductCard'),
    ]),
    GalleryNavGroup('Layout', [_component('Section'), _component('Accordion')]),
    GalleryNavGroup('Content', [
      _component('Heading'),
      _component('CodeBlock'),
      _component('Quote'),
      _component('ImageGallery'),
      _component('VideoEmbed'),
      _component('Kbd'),
    ]),
    GalleryNavGroup('Data display', [
      _component('Stat'),
      _component('StatGroup'),
      _component('Avatar'),
      _component('AvatarGroup'),
      _component('DataTable'),
      _component('KeyValueList'),
      _component('Timeline'),
      _component('Progress'),
      _component('RadialProgress'),
      _component('Rating'),
      _component('TagList'),
      _component('Agenda'),
      _component('ComparisonTable'),
    ]),
    GalleryNavGroup('Charts', [
      _component('LineChart'),
      _component('AreaChart'),
      _component('BarChart'),
      _component('PieChart'),
      _component('ScatterChart'),
      _component('Heatmap'),
      _component('Sparkline'),
      _component('RadarChart'),
      _component('CandlestickChart'),
      _component('Treemap'),
      _component('SankeyChart'),
      _component('Gauge'),
    ]),
    GalleryNavGroup('Maps', [
      _component('MapView'),
      _component('RouteMap'),
      _component('LocationCard'),
      _component('PlaceList'),
    ]),
    GalleryNavGroup('Inputs', [
      _component('Combobox'),
      _component('Switch'),
      _component('DatePicker'),
      _component('ButtonGroup'),
      _component('ChipSelect'),
    ]),
    GalleryNavGroup('Feedback', [
      _component('Alert'),
      _component('Callout'),
      _component('Skeleton'),
      _component('EmptyState'),
    ]),
    GalleryNavGroup('Domain', [
      _component('WeatherCard'),
      _component('ProfileCard'),
      _component('ReceiptCard'),
      _component('EventCard'),
      _component('StockTicker'),
      _component('RecipeCard'),
    ]),
    GalleryNavGroup('Gen UI 2.0 standard', [
      _component('Box'),
      _component('Column'),
      _component('Row'),
      _component('Grid'),
      _component('GridItem'),
      _component('Card'),
      _component('Flow'),
      _component('FlowItem'),
      _component('Carousel'),
      if (gallerySamples.containsKey('Carousel cards'))
        const GalleryNavEntry('Carousel cards', sampleKey: 'Carousel cards'),
      _component('CarouselItem'),
      _component('CarouselMediaItem'),
      _component('Spacer'),
      _component('Divider'),
      _component('Tabs'),
      _component('Title'),
      _component('Text'),
      _component('Caption'),
      _component('Label'),
      _component('Bold'),
      _component('Italic'),
      _component('Underline'),
      _component('Strikethrough'),
      _component('Badge'),
      _component('Blockquote'),
      _component('Code'),
      _component('Markdown'),
      _component('Math'),
      _component('ShimmerText'),
      _component('Link'),
      _component('Tooltip'),
      _component('Button'),
      _component('Pressable'),
      _component('Form'),
      _component('TextField'),
      _component('TextArea'),
      _component('Select'),
      _component('CheckBox'),
      _component('Radio'),
      _component('RadioGroup'),
      _component('Slider'),
      _component('SegmentedControl'),
      _component('ChoicePicker'),
      _component('DateTimeInput'),
      _component('PulseIndicator'),
      _component('FlashcardFlip'),
      _component('Popover'),
      _component('PopoverTrigger'),
      _component('PopoverContent'),
      _component('Modal'),
      _component('Table'),
      _component('TableSection'),
      _component('TableRow'),
      _component('TableCell'),
      _component('List'),
      _component('ListItem'),
      _component('Chart'),
      _component('Map'),
      _component('Image'),
      _component('Icon'),
      _component('Favicon'),
      _component('Svg'),
      _component('Video'),
      _component('AudioPlayer'),
      _component('HtmlView'),
      _component('LinkCard'),
      _component('Citation'),
      _component('FollowUp'),
      _component('EntityCard'),
      _component('ImageGrid'),
    ]),
  ];

  if (gallerySamples.containsKey('Blueprint')) {
    groups.add(
      const GalleryNavGroup('Misc', [
        GalleryNavEntry('Blueprint', sampleKey: 'Blueprint'),
      ]),
    );
  }
  if (replayNames.isNotEmpty) {
    groups.add(
      GalleryNavGroup('Replays', [
        for (final name in replayNames)
          GalleryNavEntry(name, sampleKey: galleryReplayEntry(name)),
      ]),
    );
  }
  return List<GalleryNavGroup>.unmodifiable(groups);
}

/// Category label for the current gallery [entry].
String galleryEntryCategory(String entry) {
  if (galleryIsReplay(entry)) return 'Replays';
  for (final group in galleryNavGroups()) {
    for (final row in group.entries) {
      if (row.sampleKey == entry) return group.title;
    }
  }
  return 'Components';
}

/// Short title shown in the preview pane header.
String galleryEntryTitle(String entry) {
  if (galleryIsReplay(entry)) return galleryReplayName(entry);
  return entry;
}
