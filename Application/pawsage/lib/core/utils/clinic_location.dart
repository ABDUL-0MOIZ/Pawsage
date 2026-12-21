import 'package:geolocator/geolocator.dart';

typedef Point = ({double lat, double lon});

Future<Point> locateClinicUser() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw StateError('Turn on location services and try again.');
  }
  var access = await Geolocator.checkPermission();
  if (access == LocationPermission.denied) {
    access = await Geolocator.requestPermission();
  }
  if (access != LocationPermission.always &&
      access != LocationPermission.whileInUse) {
    throw StateError('Allow location access in your device settings.');
  }
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(timeLimit: Duration(seconds: 20)),
  );
  return (lat: pos.latitude, lon: pos.longitude);
}

double distanceKm(Point origin, Point clinic) =>
    Geolocator.distanceBetween(origin.lat, origin.lon, clinic.lat, clinic.lon) /
    1000;
