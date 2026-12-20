import 'package:material_ui/material_ui.dart';

import '../../../core/location/geo_point.dart';
import '../domain/entities/cafe.dart';
import '../domain/entities/cafe_review.dart';

/// Offline/preview café dataset enriched with realistic reviews and coordinates
/// so the app works seamlessly in tests and when `GOOGLE_MAPS_API_KEY` is omitted.
abstract final class MockCafeData {
  static const GeoPoint baseCenter = GeoPoint(37.7749, -122.4194);

  static const List<Cafe> nearbyCafes = [
    Cafe(
      id: 'kettled-oak',
      name: 'Kettled Oak Roasters',
      neighborhood: 'Cedar Quarter',
      address: '214 Maplewood Ave, San Francisco',
      rating: 4.9,
      reviewCount: 418,
      distanceMeters: 180,
      isOpen: true,
      hoursLabel: 'Open until 7:00 PM',
      signatureDrink: 'Cardamom Brown-Butter Cortado',
      roastProfile: 'Washed Ethiopian • Bergamot & Honey',
      amenities: [
        CafeAmenity.pourOver,
        CafeAmenity.roastery,
        CafeAmenity.oatMilk,
      ],
      latitude: 37.7758,
      longitude: -122.4182,
      mapPosition: Offset(0.54, 0.44),
      cardTint: Color(0xFF7D4E38),
      editorialSummary:
          'Small-batch roastery pouring washed Ethiopian single origins in a sunlit timber space.',
      reviews: [
        CafeReview(
          authorName: 'Maya Lin',
          rating: 5.0,
          relativeTimeDescription: '3 days ago',
          text:
              'Phenomenal bergamot pour-over and fast wifi along the window counter. Great spot to get focused morning work done.',
        ),
        CafeReview(
          authorName: 'Daniel Park',
          rating: 4.8,
          relativeTimeDescription: '2 weeks ago',
          text:
              'Cardamom cortado is unforgettable. Quiet acoustic vibe before noon.',
        ),
      ],
    ),
    Cafe(
      id: 'moss-and-mug',
      name: 'Moss & Mug Conservatory',
      neighborhood: 'Botanical Row',
      address: '89 Fernwood Ln, San Francisco',
      rating: 4.8,
      reviewCount: 294,
      distanceMeters: 310,
      isOpen: true,
      hoursLabel: 'Open until 8:30 PM',
      signatureDrink: 'Kyoto Matcha Espresso Tonic',
      roastProfile: 'Single-Origin Colombia • Cacao & Fig',
      amenities: [
        CafeAmenity.outdoorPatio,
        CafeAmenity.quietWork,
        CafeAmenity.oatMilk,
      ],
      latitude: 37.7771,
      longitude: -122.4210,
      mapPosition: Offset(0.36, 0.37),
      cardTint: Color(0xFF2E5A44),
      editorialSummary:
          'Lush plant-filled conservatory with greenhouse seating and reliable laptop tables.',
      reviews: [
        CafeReview(
          authorName: 'Elena Rostova',
          rating: 5.0,
          relativeTimeDescription: '1 week ago',
          text:
              'Tons of outlets under the oak bench, super quiet atmosphere, and plenty of room for a laptop.',
        ),
        CafeReview(
          authorName: 'Samir Patel',
          rating: 4.7,
          relativeTimeDescription: '3 weeks ago',
          text:
              'The courtyard patio feels like a botanical garden. Matcha espresso tonic is crisp.',
        ),
      ],
    ),
    Cafe(
      id: 'hearthstone-espresso',
      name: 'Hearthstone Espresso Bar',
      neighborhood: 'Old Foundry',
      address: '402 Brickworks St, San Francisco',
      rating: 4.7,
      reviewCount: 512,
      distanceMeters: 440,
      isOpen: true,
      hoursLabel: 'Open until 6:00 PM',
      signatureDrink: 'Smoked Maple Flat White',
      roastProfile: 'Natural Brazil • Toasted Hazelnut',
      amenities: [
        CafeAmenity.bakery,
        CafeAmenity.pourOver,
      ],
      latitude: 37.7739,
      longitude: -122.4150,
      mapPosition: Offset(0.67, 0.56),
      cardTint: Color(0xFF9C6644),
      editorialSummary:
          'Warm brick espresso bar known for caramelized pastries and dialled-in flat whites.',
      reviews: [
        CafeReview(
          authorName: 'Claire Bennett',
          rating: 4.8,
          relativeTimeDescription: '5 days ago',
          text:
              'Best morning cardamom bun in town. Bustling energy—better for catch-ups than deep study.',
        ),
      ],
    ),
    Cafe(
      id: 'quiet-leaf-study',
      name: 'Quiet Leaf Reading Room',
      neighborhood: 'Alder Square',
      address: '17 Elm Terrace, San Francisco',
      rating: 4.8,
      reviewCount: 186,
      distanceMeters: 590,
      isOpen: true,
      hoursLabel: 'Open until 10:00 PM',
      signatureDrink: 'Oat Honey Cinnamon Latte',
      roastProfile: 'Guatemala Antigua • Milk Chocolate',
      amenities: [
        CafeAmenity.quietWork,
        CafeAmenity.oatMilk,
        CafeAmenity.pourOver,
      ],
      latitude: 37.7782,
      longitude: -122.4148,
      mapPosition: Offset(0.69, 0.30),
      cardTint: Color(0xFF5A4235),
      editorialSummary:
          'Late-night study café with library lighting, communal oak desks, and power outlets at every seat.',
      reviews: [
        CafeReview(
          authorName: 'Noah Brooks',
          rating: 5.0,
          relativeTimeDescription: '2 days ago',
          text:
              'Built for remote work and study sessions. Fast wi-fi, quiet playlist, and power outlets everywhere.',
        ),
      ],
    ),
    Cafe(
      id: 'copper-kettle-lab',
      name: 'Copper Kettle Brew Lab',
      neighborhood: 'Riverfront',
      address: '112 Canal Walk, San Francisco',
      rating: 4.6,
      reviewCount: 239,
      distanceMeters: 760,
      isOpen: false,
      hoursLabel: 'Closed • Opens 7:00 AM',
      signatureDrink: 'V60 Gesha Flight',
      roastProfile: 'Panama Boquete • Jasmine & Peach',
      amenities: [
        CafeAmenity.pourOver,
        CafeAmenity.roastery,
      ],
      latitude: 37.7718,
      longitude: -122.4235,
      mapPosition: Offset(0.28, 0.62),
      cardTint: Color(0xFF8C5338),
      editorialSummary:
          'Experimental tasting bar specializing in competition-grade pour-over flights.',
      reviews: [
        CafeReview(
          authorName: 'Tariq Hassan',
          rating: 4.7,
          relativeTimeDescription: '1 month ago',
          text:
              'Baristas walk you through every tasting note on the Panama Gesha flight.',
        ),
      ],
    ),
    Cafe(
      id: 'velvet-crema-bakery',
      name: 'Velvet Crema & Tartine',
      neighborhood: 'Cedar Quarter',
      address: '305 Linden Blvd, San Francisco',
      rating: 4.7,
      reviewCount: 342,
      distanceMeters: 920,
      isOpen: true,
      hoursLabel: 'Open until 5:30 PM',
      signatureDrink: 'Pistachio Rose Macchiato',
      roastProfile: 'House Blend • Caramel & Roasted Almond',
      amenities: [
        CafeAmenity.bakery,
        CafeAmenity.outdoorPatio,
      ],
      latitude: 37.7795,
      longitude: -122.4230,
      mapPosition: Offset(0.41, 0.22),
      cardTint: Color(0xFF6B4C3B),
      editorialSummary:
          'Artisan sourdough bakery and espresso counter with sunny sidewalk tables.',
      reviews: [
        CafeReview(
          authorName: 'Sofia Rossi',
          rating: 4.8,
          relativeTimeDescription: '6 days ago',
          text:
              'Pistachio macchiato and almond croissant on the sunny patio are unbeatable.',
        ),
      ],
    ),
    Cafe(
      id: 'pinecone-roastery',
      name: 'Pinecone Micro-Roastery',
      neighborhood: 'North Hill',
      address: '620 Summit Crest, San Francisco',
      rating: 4.9,
      reviewCount: 158,
      distanceMeters: 1180,
      isOpen: false,
      hoursLabel: 'Closed • Opens 7:30 AM',
      signatureDrink: 'Cascara Cold Foam Brew',
      roastProfile: 'Kenya AA • Blackcurrant & Blood Orange',
      amenities: [
        CafeAmenity.roastery,
        CafeAmenity.pourOver,
        CafeAmenity.quietWork,
      ],
      latitude: 37.7810,
      longitude: -122.4110,
      mapPosition: Offset(0.79, 0.43),
      cardTint: Color(0xFF39664E),
      editorialSummary:
          'Hilltop micro-roastery featuring bright East African lots and quiet upstairs loft seating.',
      reviews: [
        CafeReview(
          authorName: 'Liam Chen',
          rating: 4.9,
          relativeTimeDescription: '2 weeks ago',
          text:
              'Upstairs loft is super quiet for deep work with reliable wifi and great natural light.',
        ),
      ],
    ),
    Cafe(
      id: 'amber-press',
      name: 'Amber Press Collective',
      neighborhood: 'South Market',
      address: '54 Artisan Alley, San Francisco',
      rating: 4.4,
      reviewCount: 204,
      distanceMeters: 1350,
      isOpen: true,
      hoursLabel: 'Open until 9:00 PM',
      signatureDrink: 'Nitro Vanilla Bean Cold Brew',
      roastProfile: 'Sumatra Mandheling • Cedar & Dark Cocoa',
      amenities: [
        CafeAmenity.quietWork,
        CafeAmenity.outdoorPatio,
        CafeAmenity.oatMilk,
      ],
      latitude: 37.7698,
      longitude: -122.4170,
      mapPosition: Offset(0.55, 0.72),
      cardTint: Color(0xFF83583B),
      editorialSummary:
          'Co-working friendly espresso studio with nitro cold brew on tap and shaded alley patio.',
      reviews: [
        CafeReview(
          authorName: 'Hannah Kim',
          rating: 4.5,
          relativeTimeDescription: '4 days ago',
          text:
              'Great wifi, big desk tables for laptop work, and smooth nitro cold brew.',
        ),
      ],
    ),
  ];

  /// Re-anchors mock cafés around [center] if the user's real GPS is elsewhere,
  /// so preview mode always displays nearby distances and pins on GoogleMap.
  static List<Cafe> anchoredAround(GeoPoint center, {int? maxRadiusMeters}) {
    final latDelta = center.latitude - baseCenter.latitude;
    final lngDelta = center.longitude - baseCenter.longitude;

    final list = nearbyCafes.map((cafe) {
      final lat = cafe.latitude + latDelta;
      final lng = cafe.longitude + lngDelta;
      final distance = center.distanceMetersTo(GeoPoint(lat, lng)).round();
      return Cafe(
        id: cafe.id,
        name: cafe.name,
        neighborhood: cafe.neighborhood,
        address: cafe.address,
        rating: cafe.rating,
        reviewCount: cafe.reviewCount,
        distanceMeters: distance,
        isOpen: cafe.isOpen,
        hoursLabel: cafe.hoursLabel,
        signatureDrink: cafe.signatureDrink,
        roastProfile: cafe.roastProfile,
        amenities: cafe.amenities,
        latitude: lat,
        longitude: lng,
        mapPosition: cafe.mapPosition,
        cardTint: cafe.cardTint,
        photoUrls: cafe.photoUrls,
        reviews: cafe.reviews,
        editorialSummary: cafe.editorialSummary,
      );
    }).where((cafe) {
      if (maxRadiusMeters == null) return true;
      return cafe.distanceMeters <= maxRadiusMeters;
    }).toList()
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    return list;
  }
}
