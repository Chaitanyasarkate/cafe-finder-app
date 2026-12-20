import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/cafe.dart';
import '../../domain/entities/cafe_route.dart';

/// Formats and shares café links and multi-stop Coffee Crawl itineraries.
abstract final class CafeShareHelper {
  static String googleMapsUrlForCafe(Cafe cafe) {
    return 'https://www.google.com/maps/search/?api=1&query=${cafe.latitude},${cafe.longitude}';
  }

  static String buildCafeShareText(
    Cafe cafe, {
    String? tastingNote,
  }) {
    final buffer = StringBuffer()
      ..writeln('${cafe.name} (${cafe.rating.toStringAsFixed(1)}★)')
      ..writeln(cafe.address)
      ..writeln('Signature: ${cafe.signatureDrink}')
      ..writeln(cafe.hoursLabel);

    if (tastingNote != null && tastingNote.trim().isNotEmpty) {
      buffer.writeln('Tasting Note: "${tastingNote.trim()}"');
    }

    buffer.write(googleMapsUrlForCafe(cafe));
    return buffer.toString();
  }

  static String buildCoffeeCrawlShareText({
    required List<Cafe> stops,
    CafeRoute? route,
  }) {
    final buffer = StringBuffer()..writeln('Coffee Crawl Itinerary (${stops.length} stops)');
    if (route != null) {
      buffer.writeln(
        '${route.travelMode.label}: ${route.formattedDuration} • ${route.formattedDistance}',
      );
    }
    buffer.writeln();

    for (var i = 0; i < stops.length; i++) {
      final stop = stops[i];
      buffer.writeln('${i + 1}. ${stop.name} (${stop.rating.toStringAsFixed(1)}★)');
      buffer.writeln('   ${stop.address}');
    }

    if (stops.isNotEmpty) {
      final destination = stops.last;
      final waypoints = stops.length > 1
          ? stops
              .sublist(0, stops.length - 1)
              .map((c) => '${c.latitude},${c.longitude}')
              .join('|')
          : '';
      final dirUrl = StringBuffer(
        'https://www.google.com/maps/dir/?api=1&destination=${destination.latitude},${destination.longitude}',
      );
      if (waypoints.isNotEmpty) {
        dirUrl.write('&waypoints=$waypoints');
      }
      buffer
        ..writeln()
        ..write(dirUrl.toString());
    }

    return buffer.toString();
  }

  static Future<bool> shareText(String text, {String? subject}) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: subject,
        ),
      );
      return true;
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      return false;
    }
  }
}
