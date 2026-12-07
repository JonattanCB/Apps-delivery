import 'dart:math' as math;

double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  double rad(double value) => value * math.pi / 180;
  final a =
      math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(rad(lng2 - lng1) / 2), 2);
  return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

// Country viewport used for initial map framing and legacy location cleanup.
// Delivery coverage is still determined by the backend, not this rectangle.
bool inPeruViewport(double lat, double lng) =>
    lat >= -18.4 && lat <= .1 && lng >= -81.4 && lng <= -68.6;
