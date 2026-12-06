// The playground's component previews (a2ui.open.bot and samples/*.ts),
// for the components this version draws. A part that only renders inside
// its parent (GridItem, TableRow, ListItem) uses the preview its page shows.
// The menu lists them by name.

import 'dart:collection';

import 'package:a2ui_kit/macros.dart' show expandMacroSample;

/// One gallery entry: the surface and, when props bind into it, the data.
class GallerySample {
  /// A surface of [components], optionally seeded with [data].
  GallerySample(this.components, {this.data});

  /// The component messages, root id `root`.
  final List<Map<String, Object?>> components;

  /// The data model, for `{"@path": "/..."}` props.
  final Map<String, Object?>? data;
}

/// The incidents table shared by TableSection, TableRow and TableCell.
final List<Map<String, Object?>> _incidents = [
  {
    'id': 'root',
    'component': 'Table',
    'caption': 'Open incidents',
    'children': ['head', 'body'],
  },
  {
    'id': 'head',
    'component': 'TableSection',
    'header': true,
    'children': ['head_row'],
  },
  {
    'id': 'head_row',
    'component': 'TableRow',
    'children': ['h1', 'h2'],
  },
  {'id': 'h1', 'component': 'TableCell', 'header': true, 'text': 'Service'},
  {'id': 'h2', 'component': 'TableCell', 'header': true, 'text': 'Status'},
  {
    'id': 'body',
    'component': 'TableSection',
    'children': ['r1', 'r2'],
  },
  {
    'id': 'r1',
    'component': 'TableRow',
    'children': ['r1a', 'r1b'],
  },
  {'id': 'r1a', 'component': 'TableCell', 'text': 'Search'},
  {
    'id': 'r1b',
    'component': 'TableCell',
    'children': ['r1b_badge'],
  },
  {
    'id': 'r1b_badge',
    'component': 'Badge',
    'label': 'Degraded',
    'color': 'warning',
  },
  {
    'id': 'r2',
    'component': 'TableRow',
    'children': ['r2a', 'r2b'],
  },
  {'id': 'r2a', 'component': 'TableCell', 'text': 'Billing'},
  {
    'id': 'r2b',
    'component': 'TableCell',
    'children': ['r2b_badge'],
  },
  {
    'id': 'r2b_badge',
    'component': 'Badge',
    'label': 'Resolved',
    'color': 'success',
  },
];

/// The release-highlights carousel shared by Carousel and CarouselItem.
final List<Map<String, Object?>> _carousel = [
  {
    'id': 'root',
    'component': 'Carousel',
    'label': 'Release highlights',
    'visibleItems': 2,
    'children': ['s1', 's2', 's3'],
  },
  {
    'id': 's1',
    'component': 'CarouselItem',
    'children': ['s1_t', 's1_c'],
  },
  {'id': 's1_t', 'component': 'Title', 'text': 'Faster deploys'},
  {
    'id': 's1_c',
    'component': 'Caption',
    'text': 'Builds start in under ten seconds.',
  },
  {
    'id': 's2',
    'component': 'CarouselItem',
    'children': ['s2_t', 's2_c'],
  },
  {'id': 's2_t', 'component': 'Title', 'text': 'Audit log'},
  {
    'id': 's2_c',
    'component': 'Caption',
    'text': 'Every change, who made it and when.',
  },
  {
    'id': 's3',
    'component': 'CarouselItem',
    'children': ['s3_t', 's3_c'],
  },
  {'id': 's3_t', 'component': 'Title', 'text': 'Usage alerts'},
  {
    'id': 's3_c',
    'component': 'Caption',
    'text': 'A heads-up before you reach a limit.',
  },
];

/// One plan card for [_carouselCards]: a fixed-width Card with icon, badge,
/// copy and a CTA.
List<Map<String, Object?>> _carouselCard({
  required String id,
  required String icon,
  required String badge,
  required String badgeColor,
  required String title,
  required String caption,
  required String price,
  required String cta,
}) => [
  {
    'id': id,
    'component': 'CarouselItem',
    'width': 56,
    'children': ['${id}_card'],
  },
  {
    'id': '${id}_card',
    'component': 'Card',
    'variant': 'outline',
    'padding': 4,
    'gap': 3,
    'children': [
      '${id}_head',
      '${id}_title',
      '${id}_caption',
      '${id}_price',
      '${id}_cta',
    ],
  },
  {
    'id': '${id}_head',
    'component': 'Row',
    'align': 'center',
    'justify': 'spaceBetween',
    'children': ['${id}_icon', '${id}_badge'],
  },
  {
    'id': '${id}_icon',
    'component': 'Icon',
    'name': icon,
    'size': 'lg',
    'label': title,
  },
  {
    'id': '${id}_badge',
    'component': 'Badge',
    'label': badge,
    'color': badgeColor,
  },
  {'id': '${id}_title', 'component': 'Title', 'text': title},
  {'id': '${id}_caption', 'component': 'Caption', 'text': caption},
  {
    'id': '${id}_price',
    'component': 'Text',
    'text': price,
    'fontWeight': 'semibold',
  },
  {
    'id': '${id}_cta',
    'component': 'Button',
    'label': cta,
    'variant': 'primary',
    'block': true,
  },
];

/// A denser carousel of plan cards, for the gallery's second Carousel entry.
final List<Map<String, Object?>> _carouselCards = [
  {
    'id': 'root',
    'component': 'Carousel',
    'label': 'Plans',
    'children': ['starter', 'pro', 'team', 'enterprise'],
  },
  ..._carouselCard(
    id: 'starter',
    icon: 'zap',
    badge: 'Free',
    badgeColor: 'secondary',
    title: 'Starter',
    caption: 'One project, community support, and the shared runner pool.',
    price: r'$0 / mo',
    cta: 'Start free',
  ),
  ..._carouselCard(
    id: 'pro',
    icon: 'rocket',
    badge: 'Popular',
    badgeColor: 'info',
    title: 'Pro',
    caption: 'Unlimited projects, audit log, and usage alerts before a limit.',
    price: r'$24 / seat',
    cta: 'Upgrade',
  ),
  ..._carouselCard(
    id: 'team',
    icon: 'users',
    badge: 'Teams',
    badgeColor: 'success',
    title: 'Team',
    caption: 'SSO, shared drafts, and a dedicated success manager.',
    price: r'$48 / seat',
    cta: 'Talk to sales',
  ),
  ..._carouselCard(
    id: 'enterprise',
    icon: 'building-2',
    badge: 'Custom',
    badgeColor: 'warning',
    title: 'Enterprise',
    caption: 'VPC deploy, custom SLAs, and a named solutions architect.',
    price: 'Contact us',
    cta: 'Book a call',
  ),
];

/// The sample surfaces of the gallery, listed by name.
final Map<String, GallerySample> gallerySamples = SplayTreeMap.of({
  // Layout.
  'Section': GallerySample([
    {
      'id': 'root',
      'component': 'Section',
      'eyebrow': 'Overview',
      'title': 'This week',
      'description': 'Activity across your workspace.',
      'children': ['g'],
    },
    {
      'id': 'g',
      'component': 'Row',
      'wrap': 'wrap',
      'children': ['a', 'b'],
    },
    {'id': 'a', 'component': 'Stat', 'label': 'Commits', 'value': '342'},
    {'id': 'b', 'component': 'Stat', 'label': 'PRs merged', 'value': '57'},
  ]),
  // Content.
  'Heading': GallerySample([
    {
      'id': 'root',
      'component': 'Heading',
      'eyebrow': 'Trip plan',
      'text': 'Three days in Tokyo',
      'subtitle':
          'Food markets, quiet temples and one very late night in Shinjuku.',
    },
  ]),
  'Quote': GallerySample([
    {
      'id': 'root',
      'component': 'Quote',
      'text': 'The best interface is the one that shows up already filled in.',
      'author': 'Maya Chen',
      'role': 'Head of Design, Lattice',
    },
  ]),
  // Maps.
  'MapView': GallerySample([
    {
      'id': 'root',
      'component': 'MapView',
      'title': 'Weekend in Lisbon',
      'height': 340,
      'markers': [
        {
          'name': 'Belém Tower',
          'lat': 38.6916,
          'lon': -9.216,
          'description': '16th century fortified tower',
        },
        {'name': 'Jerónimos Monastery', 'lat': 38.6979, 'lon': -9.2068},
        {'name': 'LX Factory', 'lat': 38.7036, 'lon': -9.1786},
        {'name': 'Time Out Market', 'lat': 38.7069, 'lon': -9.1459},
        {'name': 'São Jorge Castle', 'lat': 38.7139, 'lon': -9.1335},
        {'name': 'Miradouro da Graça', 'lat': 38.7163, 'lon': -9.1311},
      ],
    },
  ]),
  'RouteMap': GallerySample([
    {
      'id': 'root',
      'component': 'RouteMap',
      'title': 'Cycling route',
      'from': 'Golden Gate Park',
      'to': 'Ferry Building',
      'distance': '8.4 km',
      'duration': '32 min',
      'height': 300,
      'coordinates': [
        [-122.4862, 37.7694],
        [-122.4655, 37.7712],
        [-122.4536, 37.7727],
        [-122.4473, 37.7726],
        [-122.4378, 37.7733],
        [-122.4313, 37.7734],
        [-122.4248, 37.7745],
        [-122.4192, 37.7752],
        [-122.4135, 37.7799],
        [-122.4078, 37.7843],
        [-122.4019, 37.7891],
        [-122.3966, 37.7935],
        [-122.3936, 37.7955],
      ],
    },
  ]),
  'LocationCard': GallerySample([
    {
      'id': 'root',
      'component': 'LocationCard',
      'name': 'Blue Bottle Coffee',
      'address': '66 Mint St, San Francisco, CA 94103',
      'lat': 37.7825,
      'lon': -122.4073,
      'category': 'Coffee shop',
      'rating': 4.6,
      'hours': 'Open until 6 PM',
    },
  ]),
  'WeatherCard': GallerySample([
    {
      'id': 'root',
      'component': 'WeatherCard',
      'location': 'San Francisco, CA',
      'temp': 18,
      'condition': 'Partly cloudy',
      'icon': 'cloud-sun',
      'high': 21,
      'low': 12,
      'feels': 17,
      'humidity': 68,
      'wind': 19,
      'unit': 'C',
      'hourly': [
        {'label': 'Now', 'temp': 18, 'icon': 'cloud-sun'},
        {'label': '2 PM', 'temp': 20, 'icon': 'sun'},
        {'label': '3 PM', 'temp': 21, 'icon': 'sun'},
        {'label': '4 PM', 'temp': 20, 'icon': 'cloud-sun'},
        {'label': '5 PM', 'temp': 18, 'icon': 'cloud', 'precip': 10},
        {'label': '6 PM', 'temp': 16, 'icon': 'fog', 'precip': 20},
        {'label': '7 PM', 'temp': 15, 'icon': 'drizzle', 'precip': 40},
      ],
      'daily': [
        {'label': 'Today', 'min': 12, 'max': 21, 'icon': 'cloud-sun'},
        {'label': 'Thu', 'min': 11, 'max': 17, 'icon': 'rain', 'precip': 70},
        {'label': 'Fri', 'min': 10, 'max': 15, 'icon': 'storm', 'precip': 85},
        {'label': 'Sat', 'min': 11, 'max': 19, 'icon': 'cloud'},
        {'label': 'Sun', 'min': 13, 'max': 24, 'icon': 'sun'},
      ],
    },
  ]),
  'ProfileCard': GallerySample([
    {
      'id': 'root',
      'component': 'ProfileCard',
      'name': 'Maya Chen',
      'role': 'Staff Engineer',
      'company': 'Northwind',
      'avatar': 'https://i.pravatar.cc/150?img=47',
      'location': 'Seattle, WA',
      'bio':
          'Builds the realtime sync layer and mentors the platform team. '
          'Previously led infra at a payments startup.',
      'email': 'maya@northwind.dev',
      'phone': '+1 206 555 0142',
      'website': 'https://mayachen.dev',
      'tags': ['Distributed systems', 'Rust', 'TypeScript'],
      'stats': [
        {'label': 'Projects', 'value': '24'},
        {'label': 'Reviews', 'value': '1.2k'},
        {'label': 'Years', 'value': '9'},
      ],
    },
  ]),
  'ReceiptCard': GallerySample([
    {
      'id': 'root',
      'component': 'ReceiptCard',
      'merchant': 'Fieldnote Supply Co.',
      'orderId': '#FN-48213',
      'date': 'Oct 14, 2026',
      'status': 'Paid',
      'currency': 'USD',
      'items': [
        {'name': 'Dot grid notebook, A5', 'qty': 2, 'price': 18},
        {
          'name': 'Brass fountain pen',
          'qty': 1,
          'price': 64,
          'note': 'Fine nib, engraved',
        },
        {'name': 'Ink cartridges, blue black', 'qty': 3, 'price': 6.5},
      ],
      'shipping': 0,
      'discount': 10,
      'tax': 9.62,
      'payment': 'Visa ending 4242',
    },
  ]),
  'EventCard': GallerySample([
    {
      'id': 'root',
      'component': 'EventCard',
      'title': 'Agentic UI Meetup: Generative interfaces in production',
      'image':
          'https://images.unsplash.com/photo-1540575467063-178a50c2df87?w=900&q=80&auto=format&fit=crop',
      'date': '2026-11-14',
      'time': '6:30 PM to 9:00 PM',
      'venue': 'The Foundry, 512 Market St, San Francisco',
      'host': 'Bay Area AI Builders',
      'description':
          'Three short talks on streaming UI from agents, then demos '
          'and open floor.',
      'attendees': 148,
      'tags': ['In person', 'Free', 'Talks'],
      'actionLabel': 'RSVP',
      'onAction': {
        'event': {
          'name': 'rsvp',
          'context': {'event': 'agentic-ui-meetup'},
        },
      },
    },
  ]),
  'StockTicker': GallerySample([
    {
      'id': 'root',
      'component': 'StockTicker',
      'symbol': 'HLVR',
      'name': 'Kestrel Robotics Inc.',
      'price': 182.47,
      'change': 3.21,
      'changePct': 1.79,
      'currency': 'USD',
      'sample': true,
      'series': [
        176.2,
        177.1,
        176.4,
        178.3,
        177.9,
        179.6,
        179.1,
        180.4,
        179.8,
        181.2,
        180.6,
        181.9,
        182.8,
        182.1,
        182.47,
      ],
      'stats': [
        {'label': 'Open', 'value': '179.40'},
        {'label': 'High', 'value': '183.12'},
        {'label': 'Low', 'value': '178.95'},
        {'label': 'Volume', 'value': '24.1M'},
        {'label': 'Mkt cap', 'value': '412B'},
        {'label': 'P/E', 'value': '31.4'},
      ],
    },
  ]),
  'RecipeCard': GallerySample([
    {
      'id': 'root',
      'component': 'RecipeCard',
      'title': 'Basil pesto farfalle with blistered tomatoes',
      'image':
          'https://images.unsplash.com/photo-1473093295043-cdd812d0e601?w=1000&q=80&auto=format&fit=crop',
      'time': '25 min',
      'servings': 2,
      'difficulty': 'Easy',
      'tags': ['Vegetarian'],
      'ingredients': [
        '200 g farfalle',
        '2 cups fresh basil leaves',
        '30 g pine nuts, toasted',
        '1 clove garlic',
        '40 g parmesan, grated',
        '80 ml olive oil',
        '150 g cherry tomatoes',
      ],
      'steps': [
        [
          'Cook the farfalle in well salted water until al dente. ',
          'Save a cup of pasta water.',
        ].join(),
        [
          'Blend basil, pine nuts, garlic and parmesan, then stream in ',
          'the olive oil until smooth.',
        ].join(),
        'Blister the tomatoes in a hot pan with a little oil, about 3 minutes.',
        [
          'Toss pasta with pesto and a splash of pasta water until glossy, ',
          'then top with the tomatoes.',
        ].join(),
      ],
    },
  ]),
  'PlaceList': GallerySample([
    {
      'id': 'root',
      'component': 'PlaceList',
      'title': 'Ramen near Shibuya',
      'source': 'Sample data',
      'places': [
        {
          'name': 'Ichiran Shibuya',
          'lat': 35.6614,
          'lon': 139.7005,
          'address': '1-22-7 Jinnan, Shibuya',
          'category': 'Tonkotsu',
          'rating': 4.5,
          'distanceKm': 0.4,
        },
        {
          'name': 'Afuri Ebisu',
          'lat': 35.6467,
          'lon': 139.7087,
          'address': '1-1-7 Ebisu, Shibuya',
          'category': 'Yuzu shio',
          'rating': 4.4,
          'distanceKm': 1.6,
        },
        {
          'name': 'Nagi Shinjuku Golden Gai',
          'lat': 35.6941,
          'lon': 139.7046,
          'address': '1-1-10 Kabukicho, Shinjuku',
          'category': 'Niboshi',
          'rating': 4.3,
          'distanceKm': 3.7,
        },
        {
          'name': 'Kikanbo Kanda',
          'lat': 35.6936,
          'lon': 139.7712,
          'address': '2-10-9 Kajicho, Chiyoda',
          'category': 'Spicy miso',
          'rating': 4.4,
          'distanceKm': 8.1,
        },
        {
          'name': 'Tsuta Yoyogi-Uehara',
          'lat': 35.6687,
          'lon': 139.6797,
          'address': '3-2-4 Nishihara, Shibuya',
          'category': 'Shoyu',
          'rating': 4.2,
          'distanceKm': 2.4,
        },
      ],
    },
  ]),
  // Data display.
  'Agenda': GallerySample([
    {
      'id': 'root',
      'component': 'Agenda',
      'title': 'This week',
      'days': [
        {
          'date': '2026-10-15',
          'label': 'Today',
          'events': [
            {
              'time': '9:30 AM',
              'title': 'Design review: billing page',
              'location': 'Room 4B',
              'tone': 'accent',
            },
            {
              'time': '1:00 PM',
              'title': 'Lunch with Priya',
              'location': 'Tartine, Mission St',
              'tone': 'positive',
            },
            {
              'time': '4:30 PM',
              'title': 'Incident retro',
              'location': 'Zoom',
              'tone': 'warning',
            },
          ],
        },
        {
          'date': '2026-10-16',
          'events': [
            {
              'time': '10:00 AM',
              'title': 'Q4 planning',
              'location': 'Main conference room',
              'tone': 'info',
            },
            {'time': '3:00 PM', 'title': '1:1 with Leo', 'tone': 'accent'},
          ],
        },
        {'date': '2026-10-17', 'events': <Object?>[]},
      ],
    },
  ]),
  'Timeline': GallerySample([
    {
      'id': 'root',
      'component': 'Timeline',
      'items': [
        {
          'title': 'Order confirmed',
          'time': 'Oct 14, 9:42 AM',
          'status': 'done',
        },
        {
          'title': 'Packed at Reno warehouse',
          'time': 'Oct 14, 4:10 PM',
          'description': '3 items in one box, 2.4 kg.',
          'status': 'done',
        },
        {
          'title': 'In transit',
          'time': 'Oct 15, 7:05 AM',
          'description': 'Left the Sacramento hub, next stop Oakland.',
          'status': 'current',
          'icon': 'truck',
        },
        {
          'title': 'Out for delivery',
          'time': 'Est. Oct 16',
          'status': 'upcoming',
        },
        {'title': 'Delivered', 'status': 'upcoming'},
      ],
    },
  ]),
  'ComparisonTable': GallerySample([
    {
      'id': 'root',
      'component': 'ComparisonTable',
      'title': 'Pick a plan',
      'options': ['Starter', 'Pro', 'Enterprise'],
      'highlight': 1,
      'rows': [
        {
          'feature': 'Price per seat',
          'values': <Object?>[r'$0', r'$24/mo', 'Custom'],
        },
        {
          'feature': 'Projects',
          'values': <Object?>[3, 'Unlimited', 'Unlimited'],
        },
        {
          'feature': 'SSO and SAML',
          'values': <Object?>[false, true, true],
        },
        {
          'feature': 'Audit log',
          'values': <Object?>[false, true, true],
        },
        {
          'feature': 'Dedicated support',
          'values': <Object?>[false, false, true],
        },
        {
          'feature': 'Uptime SLA',
          'values': <Object?>['', '99.9%', '99.99%'],
        },
      ],
    },
  ]),
  'Progress': GallerySample([
    {
      'id': 'root',
      'component': 'Progress',
      'label': 'Storage used',
      'value': 72,
      'caption': '72 GB of 100 GB, resets Nov 1',
      'tone': 'accent',
    },
  ]),
  'Rating': GallerySample([
    {
      'id': 'root',
      'component': 'Rating',
      'value': 4.6,
      'count': 1284,
      'label': 'Customer rating',
    },
  ]),
  // Official docs sample (a2ui-playground …/components/TagList).
  'TagList': GallerySample([
    {
      'id': 'root',
      'component': 'TagList',
      'tags': [
        'TypeScript',
        'React 19',
        'Edge runtime',
        'Postgres',
        'OpenTelemetry',
        'Tailwind',
        'pnpm',
      ],
    },
  ]),
  'StatGroup': GallerySample([
    {
      'id': 'root',
      'component': 'StatGroup',
      'items': [
        {'label': 'Visitors', 'value': '84,210', 'delta': '+8.1%'},
        {'label': 'Signups', 'value': 2318, 'delta': '+14.6%'},
        {
          'label': 'Conversion',
          'value': '2.75%',
          'delta': '-0.3%',
          'trend': 'down',
        },
        {
          'label': 'Avg. session',
          'value': '4m 12s',
          'delta': '0.0%',
          'trend': 'flat',
        },
      ],
    },
  ]),
  'Avatar': GallerySample([
    {
      'id': 'root',
      'component': 'Avatar',
      'name': 'Maya Okafor',
      'subtitle': 'Staff engineer, Platform',
      'size': 'lg',
      'status': 'online',
    },
  ]),
  'AvatarGroup': GallerySample([
    {
      'id': 'root',
      'component': 'AvatarGroup',
      'max': 5,
      'label': '9 reviewers on this PR',
      'people': [
        {'name': 'Maya Okafor'},
        {'name': 'Leo Brandt'},
        {'name': 'Priya Raman'},
        {'name': 'Tomás Herrera'},
        {'name': 'Ines Duval'},
        {'name': 'Sam Whitaker'},
        {'name': 'Kenji Mori'},
        {'name': 'Ana Silva'},
        {'name': 'Ravi Patel'},
      ],
    },
  ]),
  'DataTable': GallerySample([
    {
      'id': 'root',
      'component': 'DataTable',
      'title': 'Top accounts',
      'searchable': true,
      'pageSize': 5,
      'columns': [
        {'key': 'account', 'label': 'Account'},
        {'key': 'plan', 'label': 'Plan', 'format': 'badge'},
        {'key': 'status', 'label': 'Status', 'format': 'badge'},
        {'key': 'mrr', 'label': 'MRR', 'format': 'currency'},
        {'key': 'growth', 'label': 'Growth', 'format': 'percent'},
        {'key': 'seats', 'label': 'Seats', 'format': 'number'},
        {'key': 'renewal', 'label': 'Renewal', 'format': 'date'},
      ],
      'rows': [
        {
          'account': 'Northwind Labs',
          'plan': 'Enterprise',
          'status': 'Active',
          'mrr': 12400,
          'growth': 18.2,
          'seats': 240,
          'renewal': '2027-02-14',
        },
        {
          'account': 'Kestrel Robotics',
          'plan': 'Scale',
          'status': 'Active',
          'mrr': 6850,
          'growth': 9.4,
          'seats': 96,
          'renewal': '2026-12-01',
        },
        {
          'account': 'Helix Health',
          'plan': 'Enterprise',
          'status': 'Pending',
          'mrr': 9800,
          'growth': 4.1,
          'seats': 180,
          'renewal': '2026-11-20',
        },
        {
          'account': 'Lumen Studio',
          'plan': 'Pro',
          'status': 'Active',
          'mrr': 1240,
          'growth': 22.7,
          'seats': 18,
          'renewal': '2027-01-09',
        },
        {
          'account': 'Orbit Freight',
          'plan': 'Scale',
          'status': 'Overdue',
          'mrr': 4300,
          'growth': -3.6,
          'seats': 64,
          'renewal': '2026-10-30',
        },
        {
          'account': 'Kestrel AI',
          'plan': 'Pro',
          'status': 'Trial',
          'mrr': 890,
          'growth': 41.0,
          'seats': 12,
          'renewal': '2026-11-05',
        },
        {
          'account': 'Bramble Foods',
          'plan': 'Starter',
          'status': 'Active',
          'mrr': 320,
          'growth': 6.5,
          'seats': 5,
          'renewal': '2027-03-22',
        },
        {
          'account': 'Quarry Finance',
          'plan': 'Enterprise',
          'status': 'Active',
          'mrr': 15100,
          'growth': 11.8,
          'seats': 310,
          'renewal': '2027-05-01',
        },
      ],
    },
  ]),
  'RadialProgress': GallerySample([
    {
      'id': 'root',
      'component': 'RadialProgress',
      'label': 'Sprint 42 completion',
      'value': 68,
      'display': '68%',
      'tone': 'positive',
    },
  ]),
  'KeyValueList': GallerySample([
    {
      'id': 'root',
      'component': 'KeyValueList',
      'title': 'Order #A-20481',
      'items': [
        {'label': 'Placed', 'value': 'Oct 14, 2026', 'hint': '9:42 AM PT'},
        {'label': 'Items', 'value': 3},
        {'label': 'Shipping', 'value': 'Express, 2 days'},
        {'label': 'Subtotal', 'value': r'$218.00'},
        {'label': 'Total', 'value': r'$236.40', 'hint': r'Incl. $18.40 tax'},
      ],
    },
  ]),
  'Stat': GallerySample([
    {
      'id': 'root',
      'component': 'Stat',
      'label': 'Monthly recurring revenue',
      'value': r'$48.2k',
      'delta': '+12.4%',
      'caption': 'vs. September, 1,284 active accounts',
      'icon': 'trending-up',
      'tone': 'default',
    },
  ]),
  // Charts.
  'LineChart': GallerySample([
    {
      'id': 'root',
      'component': 'LineChart',
      'title': 'Weekly active users',
      'subtitle': 'Web vs mobile, last 12 months',
      'format': 'compact',
      'data': [
        ..._series('Web', [
          18200, 19400, 21100, 20800, 23900, 26400, //
          25800, 28900, 31200, 33800, 35100, 38400,
        ]),
        ..._series('Mobile', [
          9800, 10900, 12600, 14100, 15900, 17200, //
          19800, 21400, 24100, 26900, 29300, 32600,
        ]),
      ],
    },
  ]),
  'AreaChart': GallerySample([
    {
      'id': 'root',
      'component': 'AreaChart',
      'title': 'Inference spend by workload',
      'subtitle': 'Stacked monthly cost, USD',
      'format': 'currency',
      'stacked': true,
      'data': [
        ..._series('Chat', [
          4200, 4800, 5600, 6100, 7300, 8100, //
          8900, 9400, 10800, 11600, 12900, 14100,
        ]),
        ..._series('Agents', [
          2100, 2600, 3300, 3900, 4400, 5200, //
          6100, 6900, 7400, 8300, 9100, 9800,
        ]),
        ..._series('Embeddings', [
          900, 950, 1100, 1180, 1260, 1400, //
          1520, 1610, 1700, 1820, 1950, 2080,
        ]),
      ],
    },
  ]),
  'BarChart': GallerySample([
    {
      'id': 'root',
      'component': 'BarChart',
      'title': 'Revenue by region',
      'subtitle': 'Quarterly, USD',
      'format': 'currency',
      'data': [
        ..._series(
          '2025',
          [412000, 298000, 186000, 94000],
          ['NA', 'EMEA', 'APAC', 'LATAM'],
        ),
        ..._series(
          '2026',
          [538000, 371000, 262000, 131000],
          ['NA', 'EMEA', 'APAC', 'LATAM'],
        ),
      ],
    },
  ]),
  'PieChart': GallerySample([
    {
      'id': 'root',
      'component': 'PieChart',
      'title': 'Traffic sources',
      'subtitle': 'Sessions, last 30 days',
      'donut': true,
      'centerLabel': 'sessions',
      'format': 'compact',
      'data': [
        {'label': 'Organic search', 'value': 48200},
        {'label': 'Direct', 'value': 27100},
        {'label': 'Referral', 'value': 14600},
        {'label': 'Social', 'value': 9800},
        {'label': 'Email', 'value': 5300},
      ],
    },
  ]),
  'ScatterChart': GallerySample([
    {
      'id': 'root',
      'component': 'ScatterChart',
      'title': 'Latency vs throughput',
      'subtitle': 'Per deployment, bubble size is replica count',
      'xLabel': 'Requests / s',
      'yLabel': 'p95 latency',
      'unit': 'ms',
      'data': [
        for (final (x, y, size, series, label) in const [
          (120, 84, 2, 'us-east', 'api-gateway'),
          (340, 112, 4, 'us-east', 'search'),
          (610, 168, 8, 'us-east', 'checkout'),
          (880, 241, 12, 'us-east', 'catalog'),
          (210, 64, 3, 'eu-west', 'auth'),
          (450, 98, 5, 'eu-west', 'search'),
          (720, 132, 9, 'eu-west', 'checkout'),
          (960, 188, 14, 'eu-west', 'catalog'),
          (300, 142, 2, 'ap-south', 'search'),
          (520, 205, 6, 'ap-south', 'checkout'),
          (690, 262, 7, 'ap-south', 'catalog'),
        ])
          {'x': x, 'y': y, 'size': size, 'series': series, 'label': label},
      ],
    },
  ]),
  'Sparkline': GallerySample([
    {
      'id': 'root',
      'component': 'Sparkline',
      'label': 'Monthly recurring revenue',
      'value': r'$184.2K',
      'delta': '+12.4%',
      'tone': 'positive',
      'values': [
        128, 131, 129, 138, 142, 140, 149, 155, 153, 162, 171, 168, 176, 184, //
      ],
    },
  ]),
  // Feedback.
  'Alert': GallerySample([
    {
      'id': 'root',
      'component': 'Alert',
      'tone': 'warning',
      'title': 'Usage at 92% of plan',
      'message':
          'You will hit the request limit in about 3 days at the current rate.',
    },
  ]),
  'Callout': GallerySample([
    {
      'id': 'root',
      'component': 'Callout',
      'title': 'Tip',
      'text':
          'Fixed-schema surfaces paint as soon as the data lands. '
          'Use them for the requests you see every day.',
      'actionLabel': 'Learn more',
      'onAction': {
        'event': {'name': 'learn_more'},
      },
    },
  ]),
  'PulseIndicator': GallerySample([
    {
      'id': 'root',
      'component': 'Row',
      'gap': 2,
      'align': 'center',
      'children': ['dot', 't'],
    },
    {'id': 'dot', 'component': 'PulseIndicator'},
    {'id': 't', 'component': 'Text', 'text': 'Live: 1,204 visitors now'},
  ]),
  // Standard layout.
  'Box': GallerySample([
    {
      'id': 'root',
      'component': 'Box',
      'gap': 1,
      'children': ['t', 'c'],
    },
    {'id': 't', 'component': 'Title', 'text': 'Box'},
    {
      'id': 'c',
      'component': 'Caption',
      'text': 'A flex column by default. Set direction to "row" for a row.',
    },
  ]),
  'Column': GallerySample([
    {
      'id': 'root',
      'component': 'Column',
      'children': ['t', 'b', 'c'],
    },
    {'id': 't', 'component': 'Title', 'text': 'Weekly summary'},
    {
      'id': 'b',
      'component': 'Text',
      'text': 'Deploys finished **12% faster** than last week.',
    },
    {'id': 'c', 'component': 'Caption', 'text': 'Updated 5 minutes ago'},
  ]),
  'Row': GallerySample([
    {
      'id': 'root',
      'component': 'Row',
      'justify': 'spaceBetween',
      'align': 'center',
      'children': ['k', 'v'],
    },
    {'id': 'k', 'component': 'Caption', 'text': 'Plan'},
    {
      'id': 'v',
      'component': 'Text',
      'text': 'Team, billed yearly',
      'fontWeight': 'semibold',
    },
  ]),
  'Grid': GallerySample([
    {
      'id': 'root',
      'component': 'Grid',
      'columns': 2,
      'gap': 4,
      'children': ['a', 'b', 'c', 'd'],
    },
    ..._stat('a', 'Visitors', '48.2K'),
    ..._stat('b', 'Signups', '1,284'),
    ..._stat('c', 'Trials', '312'),
    ..._stat('d', 'Paid', '96'),
  ]),
  'GridItem': GallerySample([
    {
      'id': 'root',
      'component': 'Grid',
      'columns': 3,
      'gap': 3,
      'children': ['wide', 'narrow'],
    },
    {
      'id': 'wide',
      'component': 'GridItem',
      'span': 2,
      'children': ['wide_t', 'wide_c'],
    },
    {'id': 'wide_t', 'component': 'Title', 'text': 'Pipeline'},
    {
      'id': 'wide_c',
      'component': 'Caption',
      'text': 'Spans two of three columns.',
    },
    {
      'id': 'narrow',
      'component': 'GridItem',
      'children': ['narrow_t', 'narrow_c'],
    },
    {'id': 'narrow_t', 'component': 'Title', 'text': 'Owner'},
    {'id': 'narrow_c', 'component': 'Caption', 'text': 'One column.'},
  ]),
  // Wide cells go down first. The squares that follow pack back into the
  // gaps those cells leave (`layout` "pack", the default).
  'Flow': GallerySample([
    {
      'id': 'root',
      'component': 'Flow',
      'columns': 3,
      'gap': 3,
      'children': [
        'notes',
        'oncall',
        'deploys',
        'reviews',
        'alerts',
        'latency',
        'people',
      ],
    },
    ..._flowCell(
      id: 'notes',
      title: 'Ship notes',
      caption: 'Twelve deploys, three reviews still open.',
      span: 2,
      aspectRatio: '2 / 1',
      align: 'start',
      background: 'surface-secondary',
    ),
    ..._flowCell(
      id: 'oncall',
      title: 'On call',
      caption: 'Ada is primary until Friday. Smaller cells pack beside these.',
      span: 2,
      aspectRatio: '2 / 1',
      align: 'start',
      background: 'surface-secondary',
    ),
    ..._flowCell(
      id: 'deploys',
      icon: 'rocket',
      title: '12',
      caption: 'Deploys',
      background: 'success',
    ),
    ..._flowCell(
      id: 'reviews',
      icon: 'check',
      title: '3',
      caption: 'Reviews',
      background: 'info',
    ),
    ..._flowCell(
      id: 'alerts',
      icon: 'bell',
      title: '1',
      caption: 'Incident',
      background: 'warning',
    ),
    ..._flowCell(
      id: 'latency',
      icon: 'zap',
      title: '42ms',
      caption: 'p95',
      background: 'discovery',
    ),
    ..._flowCell(id: 'people', icon: 'users', title: '6', caption: 'Rotation'),
  ]),
  'FlowItem': GallerySample([
    {
      'id': 'root',
      'component': 'Flow',
      'columns': 3,
      'gap': 3,
      'children': ['wide', 'side', 'a', 'b', 'c'],
    },
    ..._flowCell(
      id: 'wide',
      title: 'span 2',
      caption: 'Twice as wide, and half as tall as that width.',
      span: 2,
      aspectRatio: '2 / 1',
      align: 'start',
      background: 'surface-secondary',
    ),
    ..._flowCell(
      id: 'side',
      icon: 'square',
      title: '1×1',
      caption: 'Default cell',
      background: 'info',
    ),
    ..._flowCell(
      id: 'a',
      icon: 'circle',
      title: 'A',
      caption: 'Also a cell',
      background: 'success',
    ),
    ..._flowCell(
      id: 'b',
      icon: 'triangle',
      title: 'B',
      caption: 'Also a cell',
      background: 'warning',
    ),
    ..._flowCell(
      id: 'c',
      icon: 'star',
      title: 'C',
      caption: 'Also a cell',
      background: 'discovery',
    ),
  ]),
  'Carousel': GallerySample(_carousel),
  'Carousel cards': GallerySample(_carouselCards),
  'CarouselItem': GallerySample(_carousel),
  'Card': GallerySample(
    [
      {
        'id': 'root',
        'component': 'Card',
        'children': ['t', 'c', 'email', 'send'],
      },
      {'id': 't', 'component': 'Title', 'text': 'Invite a teammate'},
      {
        'id': 'c',
        'component': 'Caption',
        'text': 'They get an email with a sign-in link.',
      },
      {
        'id': 'email',
        'component': 'TextField',
        'label': 'Email',
        'variant': 'email',
        'placeholder': 'name@company.com',
        'value': {'@path': '/invite/email'},
      },
      {
        'id': 'send',
        'component': 'Button',
        'label': 'Send invite',
        'variant': 'primary',
      },
    ],
    data: {
      'invite': {'email': ''},
    },
  ),
  'Divider': GallerySample([
    {
      'id': 'root',
      'component': 'Column',
      'children': ['a', 'line', 'b'],
    },
    {'id': 'a', 'component': 'Text', 'text': 'Order #4821 shipped on Monday.'},
    {'id': 'line', 'component': 'Divider'},
    {'id': 'b', 'component': 'Text', 'text': 'Expected delivery: Thursday.'},
  ]),
  // Standard text.
  'Title': GallerySample([
    {
      'id': 'root',
      'component': 'Title',
      'text': 'Quarterly review',
      'size': 'xl',
    },
  ]),
  'Text': GallerySample([
    {
      'id': 'root',
      'component': 'Text',
      'text':
          'Deploys finished **12% faster** this week, '
          'and no release was rolled back.',
    },
  ]),
  'Caption': GallerySample([
    {'id': 'root', 'component': 'Caption', 'text': 'Updated 5 minutes ago'},
  ]),
  'Label': GallerySample([
    {'id': 'root', 'component': 'Label', 'text': 'Email address'},
  ]),
  'Bold': GallerySample([
    {'id': 'root', 'component': 'Bold', 'text': 'Ships on Friday'},
  ]),
  'Italic': GallerySample([
    {'id': 'root', 'component': 'Italic', 'text': 'Draft, not reviewed yet'},
  ]),
  'Underline': GallerySample([
    {'id': 'root', 'component': 'Underline', 'text': 'Read before you sign'},
  ]),
  'Strikethrough': GallerySample([
    {'id': 'root', 'component': 'Strikethrough', 'text': r'$49 per month'},
  ]),
  'Badge': GallerySample([
    {
      'id': 'root',
      'component': 'Row',
      'gap': 2,
      'children': ['a', 'b', 'c'],
    },
    {'id': 'a', 'component': 'Badge', 'label': 'Active', 'color': 'success'},
    {'id': 'b', 'component': 'Badge', 'label': 'Pending', 'color': 'warning'},
    {'id': 'c', 'component': 'Badge', 'label': 'Failed', 'color': 'danger'},
  ]),
  'Blockquote': GallerySample([
    {
      'id': 'root',
      'component': 'Blockquote',
      'text': 'Ship small changes often, and **measure** each one.',
    },
  ]),
  'Code': GallerySample([
    {
      'id': 'root',
      'component': 'Code',
      'language': 'ts',
      'text':
          'const total = items.reduce((sum, item) => sum + item.price, 0);\n'
          r'console.log(`Total: ${total}`);',
    },
  ]),
  'Markdown': GallerySample([
    {
      'id': 'root',
      'component': 'Markdown',
      'text':
          '**Next steps**\n\n'
          '1. Confirm the venue\n'
          '2. Send the invites\n'
          '3. Book travel by *Friday*',
    },
  ]),
  'Math': GallerySample([
    {
      'id': 'root',
      'component': 'Math',
      'value': r'\bar{x} = \frac{1}{n} \sum_{i=1}^{n} x_i',
      'block': true,
    },
  ]),
  'Link': GallerySample([
    {
      'id': 'root',
      'component': 'Link',
      'text': 'Read the standard catalog docs',
      'href':
          'https://docs.copilotkit.ai/generative-ui/components/standard-catalog',
    },
  ]),
  // Standard inputs.
  'Button': GallerySample([
    {
      'id': 'root',
      'component': 'Row',
      'gap': 2,
      'children': ['cancel', 'save'],
    },
    {'id': 'cancel', 'component': 'Button', 'label': 'Cancel'},
    {
      'id': 'save',
      'component': 'Button',
      'label': 'Save changes',
      'variant': 'primary',
    },
  ]),
  'Form': GallerySample(
    [
      {
        'id': 'root',
        'component': 'Form',
        'label': 'Newsletter',
        'children': ['email', 'submit'],
      },
      {
        'id': 'email',
        'component': 'TextField',
        'label': 'Email',
        'variant': 'email',
        'placeholder': 'name@company.com',
        'value': {'@path': '/form/email'},
      },
      {
        'id': 'submit',
        'component': 'Button',
        'label': 'Subscribe',
        'variant': 'primary',
        'submit': true,
      },
    ],
    data: {
      'form': {'email': ''},
    },
  ),
  'TextField': GallerySample(
    [
      {
        'id': 'root',
        'component': 'TextField',
        'label': 'Work email',
        'variant': 'email',
        'placeholder': 'name@company.com',
        'value': {'@path': '/form/email'},
      },
    ],
    data: {
      'form': {'email': ''},
    },
  ),
  'Select': GallerySample(
    [
      {
        'id': 'root',
        'component': 'Select',
        'label': 'Region',
        'value': {'@path': '/form/region'},
        'options': [
          {'value': 'us', 'label': 'United States'},
          {'value': 'eu', 'label': 'Europe'},
          {'value': 'apac', 'label': 'Asia Pacific'},
        ],
      },
    ],
    data: {
      'form': {'region': 'eu'},
    },
  ),
  'CheckBox': GallerySample(
    [
      {
        'id': 'root',
        'component': 'CheckBox',
        'label': 'Email me a weekly summary',
        'value': {'@path': '/form/digest'},
      },
    ],
    data: {
      'form': {'digest': true},
    },
  ),
  'RadioGroup': GallerySample(
    [
      {
        'id': 'root',
        'component': 'RadioGroup',
        'label': 'Plan',
        'direction': 'col',
        'value': {'@path': '/form/plan'},
        'options': [
          {'value': 'free', 'label': 'Free'},
          {'value': 'team', 'label': 'Team', 'description': 'Up to 30 seats'},
          {'value': 'enterprise', 'label': 'Enterprise'},
        ],
      },
    ],
    data: {
      'form': {'plan': 'team'},
    },
  ),
  // Standard data and media.
  'Table': GallerySample([
    {
      'id': 'root',
      'component': 'Table',
      'caption': 'Top pages',
      'columns': [
        'Page',
        {'label': 'Views', 'align': 'end'},
        {'label': 'Bounce', 'align': 'end'},
      ],
      'rows': [
        <Object?>['/pricing', 18420, '31%'],
        <Object?>['/docs/quickstart', 12950, '24%'],
        <Object?>['/blog/launch', 9310, '47%'],
      ],
    },
  ]),
  'TableSection': GallerySample(_incidents),
  'TableRow': GallerySample(_incidents),
  'TableCell': GallerySample(_incidents),
  'List': GallerySample([
    {
      'id': 'root',
      'component': 'List',
      'marker': 'number',
      'items': [
        'Connect your repository',
        'Pick a framework preset',
        'Deploy the main branch',
      ],
    },
  ]),
  'ListItem': GallerySample([
    {
      'id': 'root',
      'component': 'List',
      'marker': 'none',
      'children': ['i1', 'i2', 'i3'],
    },
    {
      'id': 'i1',
      'component': 'ListItem',
      'icon': 'users',
      'label': 'Seats',
      'value': '24 of 30',
    },
    {
      'id': 'i2',
      'component': 'ListItem',
      'icon': 'hard-drive',
      'label': 'Storage',
      'value': '61 GB',
    },
    {
      'id': 'i3',
      'component': 'ListItem',
      'icon': 'calendar',
      'label': 'Renews',
      'value': 'Dec 1',
    },
  ]),
  'Chart': GallerySample([
    {
      'id': 'root',
      'component': 'Chart',
      'chartType': 'bar',
      'title': 'Signups by week',
      'xKey': 'week',
      'series': [
        {'key': 'signups', 'label': 'Signups'},
      ],
      'data': [
        {'week': 'W1', 'signups': 120},
        {'week': 'W2', 'signups': 164},
        {'week': 'W3', 'signups': 151},
        {'week': 'W4', 'signups': 208},
      ],
    },
  ]),
  'Icon': GallerySample([
    {
      'id': 'root',
      'component': 'Row',
      'gap': 4,
      'align': 'center',
      'children': ['a', 'b', 'c', 'd'],
    },
    {
      'id': 'a',
      'component': 'Icon',
      'name': 'rocket',
      'size': 'lg',
      'label': 'Launch',
    },
    {
      'id': 'b',
      'component': 'Icon',
      'name': 'calendar',
      'size': 'lg',
      'label': 'Calendar',
    },
    {
      'id': 'c',
      'component': 'Icon',
      'name': 'map-pin',
      'size': 'lg',
      'label': 'Location',
    },
    {
      'id': 'd',
      'component': 'Icon',
      'name': 'bell',
      'size': 'lg',
      'label': 'Alerts',
    },
  ]),
  'Svg': GallerySample([
    {
      'id': 'root',
      'component': 'Svg',
      'label': 'A sun over two hills',
      'viewBox': '0 0 120 60',
      'size': 180,
      'circles': [
        {'cx': 88, 'cy': 20, 'r': 10, 'fill': 'warning'},
      ],
      'paths': [
        {'d': 'M0 60 Q30 20 60 60 Z', 'fill': 'success'},
        {'d': 'M40 60 Q75 28 120 60 Z', 'fill': 'info'},
      ],
    },
  ]),
  'FollowUp': GallerySample([
    {
      'id': 'root',
      'component': 'FollowUp',
      'title': 'Try next',
      'items': [
        'Compare with last quarter',
        'Break down by region',
        'Export as CSV',
      ],
    },
  ]),
  // Official fixture sample (standard-all.json / composites.test.tsx).
  'Citation': GallerySample([
    {
      'id': 'root',
      'component': 'Row',
      'children': ['t', 'c'],
    },
    {
      'id': 't',
      'component': 'Text',
      'text': 'Vienna has 1.9 million inhabitants.',
      'inline': true,
    },
    {
      'id': 'c',
      'component': 'Citation',
      'index': 1,
      'title': 'Vienna',
      'url': 'https://en.wikipedia.org/wiki/Vienna',
      'snippet': '1.9 million inhabitants',
    },
  ]),
  // Official macro samples, already expanded into standard components.
  'FlightCard': GallerySample(expandMacroSample('FlightCard')),
  'WeatherReport': GallerySample(expandMacroSample('WeatherReport')),
  'LinkCard': GallerySample([
    {
      'id': 'root',
      'component': 'Column',
      'gap': 3,
      'children': ['a2ui', 'kit', 'flutter'],
    },
    {
      'id': 'a2ui',
      'component': 'LinkCard',
      'href': 'https://a2ui.org',
      'title': 'A2UI',
      'description':
          'A protocol for agents to describe a UI as JSON a client renders.',
    },
    {
      'id': 'kit',
      'component': 'LinkCard',
      'href':
          'https://docs.copilotkit.ai/generative-ui/components/standard-catalog',
      'title': 'The standard catalog',
      'description':
          'Tables, charts, forms and cards an agent can emit on its own.',
      'domain': 'CopilotKit docs',
    },
    {
      'id': 'flutter',
      'component': 'LinkCard',
      'href': 'https://docs.flutter.dev',
      'title': 'Flutter documentation',
      'description': 'Build and ship the app that draws those surfaces.',
      'image': 'https://picsum.photos/id/1015/192/192',
    },
  ]),
  'EntityCard': GallerySample([
    {
      'id': 'root',
      'component': 'EntityCard',
      'title': 'Trailhead Daypack 22L',
      'subtitle': 'Backpacks',
      'description':
          'A light pack with a padded laptop sleeve and a rain cover.',
      'meta': r'$89',
      'badge': {'label': 'In stock', 'color': 'success'},
      'rating': 4.6,
      'ratingCount': 312,
    },
  ]),
  // The playground agent's stand-in: a frame sized for the component
  // whose props are still streaming, captioned with the name already
  // written. `#stops` is an id whose type has not arrived.
  'Blueprint': GallerySample([
    {
      'id': 'root',
      'component': 'Column',
      'gap': 3,
      'children': ['title', 'stat', 'chart', 'table', 'pending', 'quiet'],
    },
    {
      'id': 'title',
      'component': 'Blueprint',
      'of': 'Heading',
      'state': 'streaming',
    },
    {
      'id': 'stat',
      'component': 'Blueprint',
      'of': 'Stat',
      'state': 'streaming',
    },
    {
      'id': 'chart',
      'component': 'Blueprint',
      'of': 'BarChart',
      'state': 'streaming',
    },
    {
      'id': 'table',
      'component': 'Blueprint',
      'of': 'DataTable',
      'state': 'streaming',
    },
    {
      'id': 'pending',
      'component': 'Blueprint',
      'of': '#stops',
      'state': 'pending',
    },
    {
      'id': 'quiet',
      'component': 'Blueprint',
      'of': 'WeatherCard',
      'hideName': true,
      'state': 'streaming',
    },
  ]),
});

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// One row per value of the series [name], x from [xs] (the months).
List<Map<String, Object?>> _series(
  String name,
  List<num> values, [
  List<Object> xs = _months,
]) => [
  for (var i = 0; i < values.length; i++)
    {'x': xs[i], 'y': values[i], 'series': name},
];

/// A FlowItem [id]: an icon, a title and a caption on a tinted card.
///
/// [span] and [aspectRatio] size the cell. A wide cell leaves the icon out
/// so the title and caption can sit on the left.
List<Map<String, Object?>> _flowCell({
  required String id,
  required String title,
  required String caption,
  String? icon,
  String background = 'surface',
  int span = 1,
  String aspectRatio = '1 / 1',
  String align = 'center',
  String justify = 'center',
}) => [
  {
    'id': id,
    'component': 'FlowItem',
    'span': span,
    'aspectRatio': aspectRatio,
    'background': background,
    'padding': 4,
    'gap': 2,
    'radius': 'lg',
    'border': true,
    'align': align,
    'justify': justify,
    'children': [if (icon != null) '${id}_i', '${id}_t', '${id}_c'],
  },
  if (icon != null)
    {
      'id': '${id}_i',
      'component': 'Icon',
      'name': icon,
      'size': 'lg',
      'label': title,
    },
  {'id': '${id}_t', 'component': 'Title', 'text': title},
  {'id': '${id}_c', 'component': 'Caption', 'text': caption},
];

/// A caption over an xl title, the Grid preview's cells.
List<Map<String, Object?>> _stat(String id, String label, String value) => [
  {
    'id': id,
    'component': 'Column',
    'gap': 1,
    'children': ['${id}_k', '${id}_v'],
  },
  {'id': '${id}_k', 'component': 'Caption', 'text': label},
  {'id': '${id}_v', 'component': 'Title', 'text': value, 'size': 'xl'},
];
