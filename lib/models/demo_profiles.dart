import 'crew.dart';
import 'demo_profile.dart';
import 'place.dart';

const _littleCorner = Place(
  id: 'little-corner-cafe',
  name: 'Little Corner Café',
  area: 'Moda · Café',
  imageUrl: 'https://picsum.photos/seed/cafe1/200',
  coverAsset: 'assets/spots/little-corner.jpg',
  rating: 4.8,
  review: '"Great coffee and a quiet garden in the back. Perfect for slow Sundays."',
);

const _greenYard = Place(
  id: 'green-yard-brunch',
  name: 'Green Yard Brunch',
  area: 'Caferağa · Brunch',
  imageUrl: 'https://picsum.photos/seed/cafe2/200',
  coverAsset: 'assets/spots/green-yard.jpg',
  rating: 4.6,
  review: '"Huge brunch plates and a sunny terrace."',
);

const _sundayTable = Place(
  id: 'sunday-table',
  name: 'Sunday Table',
  area: 'Yeldeğirmeni · Brunch',
  imageUrl: 'https://picsum.photos/seed/cafe3/200',
  coverAsset: 'assets/spots/sunday-table.jpg',
  rating: 4.5,
  review: '"Long wooden tables, great for big groups."',
);

const _oliveAndCrumb = Place(
  id: 'olive-and-crumb',
  name: 'Olive & Crumb',
  area: 'Moda · Bakery',
  imageUrl: 'https://picsum.photos/seed/cafe4/200',
  coverAsset: 'assets/spots/olive-and-crumb.jpg',
  rating: 4.7,
  review: '"Fresh bread every morning and very friendly staff."',
);

const _backGarden = Place(
  id: 'back-garden',
  name: 'The Back Garden',
  area: 'Fenerbahçe · Café',
  imageUrl: 'https://picsum.photos/seed/cafe5/200',
  coverAsset: 'assets/spots/back-garden.jpg',
  rating: 4.4,
  review: '"A hidden garden close to the sea."',
);

const _nightOwl = Place(
  id: 'night-owl-bar',
  name: 'Night Owl Bar',
  area: 'Kadıköy · Bar',
  coverAsset: 'assets/spots/night-owl.jpg',
  rating: 4.6,
  review: 'A warm spot for a late catch-up with friends.',
);

const _seaside = Place(
  id: 'seaside-terrace',
  name: 'Seaside Terrace',
  area: 'Moda · Outdoors',
  coverAsset: 'assets/spots/seaside.jpg',
  rating: 4.8,
  review: 'A quiet stop for a walk and a coffee by the water.',
);

const _morningRitual = Place(
  id: 'morning-ritual',
  name: 'Morning Ritual',
  area: 'Yeldeğirmeni · Café',
  coverAsset: 'assets/spots/morning-ritual.jpg',
  rating: 4.7,
  review: 'Good coffee and plenty of light in the mornings.',
);

const _windowSeat = Place(
  id: 'window-seat',
  name: 'The Window Seat',
  area: 'Moda · Café',
  coverAsset: 'assets/spots/window-seat.jpg',
  rating: 4.5,
  review: 'A small café with a sunny window table.',
);

const _glasshouse = Place(
  id: 'glasshouse-cafe',
  name: 'Glasshouse Café',
  area: 'Fenerbahçe · Café',
  coverAsset: 'assets/spots/glasshouse.jpg',
  rating: 4.8,
  review: 'A bright, plant-filled stop for a long brunch.',
);

final demoProfiles = List<DemoProfile>.unmodifiable([
  DemoProfile(
    name: 'Tuna Genç',
    username: 'tunagenc',
    initials: 'TG',
    avatarColor: 0xFFA3473A,
    savedSpots: [_littleCorner, _nightOwl, _seaside],
    crews: sampleCrews,
    visited: 8,
  ),
  DemoProfile(
    name: 'Hande Ünaldı',
    username: 'handeunaldi',
    initials: 'HÜ',
    avatarColor: 0xFF386557,
    savedSpots: [_greenYard, _windowSeat, _oliveAndCrumb],
    crews: [sampleCrews[0]],
    visited: 6,
  ),
  DemoProfile(
    name: 'Ece Kaya',
    username: 'ecekaya',
    initials: 'EK',
    avatarColor: 0xFF9A4935,
    savedSpots: [_windowSeat, _littleCorner, _morningRitual],
    crews: [sampleCrews[0]],
    visited: 3,
  ),
  DemoProfile(
    name: 'Yusuf Ali Matyar',
    username: 'yusufalimatyar',
    initials: 'YM',
    avatarColor: 0xFF345B72,
    savedSpots: [_sundayTable, _seaside, _nightOwl],
    crews: sampleCrews,
    visited: 7,
  ),
  DemoProfile(
    name: 'Mert Aksoy',
    username: 'mertaksoy',
    initials: 'MA',
    avatarColor: 0xFF315B75,
    savedSpots: [_nightOwl, _sundayTable, _backGarden],
    crews: [sampleCrews[1]],
    visited: 5,
  ),
  DemoProfile(
    name: 'Zeynep Arslan',
    username: 'zeyneparslan',
    initials: 'ZA',
    avatarColor: 0xFF654C65,
    savedSpots: [_glasshouse, _greenYard, _windowSeat],
    crews: [sampleCrews[0]],
    visited: 6,
  ),
  DemoProfile(
    name: 'Selin Demir',
    username: 'selindemir',
    initials: 'SD',
    avatarColor: 0xFF386557,
    savedSpots: [_backGarden, _glasshouse, _seaside],
    crews: [sampleCrews[0]],
    visited: 4,
  ),
  DemoProfile(
    name: 'Kerem Öz',
    username: 'keremoz',
    initials: 'KÖ',
    avatarColor: 0xFF79496A,
    savedSpots: [_oliveAndCrumb, _morningRitual, _sundayTable],
    crews: [sampleCrews[1]],
    visited: 4,
  ),
  DemoProfile(
    name: 'Arda Tan',
    username: 'ardatan',
    initials: 'AT',
    avatarColor: 0xFF545B82,
    savedSpots: [_seaside, _backGarden, _nightOwl],
    crews: [sampleCrews[1]],
    visited: 5,
  ),
  DemoProfile(
    name: 'Duru Yıldız',
    username: 'duruyildiz',
    initials: 'DY',
    avatarColor: 0xFF755C35,
    savedSpots: [_morningRitual, _oliveAndCrumb, _glasshouse],
    crews: [sampleCrews[0]],
    visited: 6,
  ),
]);
