/// Static configuration for the campus shown in the app.
///
/// Change these values to match your own university campus.
class CampusConfig {
  CampusConfig._();

  static const String campusName = 'Main Campus';

  /// Coordinates used for the live weather request (Open-Meteo).
  /// Default: Cairo, Egypt.
  static const double latitude = 30.0444;
  static const double longitude = 31.2357;

  /// Firebase Realtime Database path that holds the announcements.
  static const String announcementsPath = 'announcements';

  /// Firestore collection that holds user profiles.
  static const String usersCollection = 'users';

  /// Useful campus facilities shown on the Campus Info screen.
  static const List<CampusFacility> facilities = [
    CampusFacility(
      name: 'Central Library',
      hours: 'Sat–Thu · 8:00 AM – 8:00 PM',
      location: 'Building A, Ground floor',
    ),
    CampusFacility(
      name: 'Student Affairs Office',
      hours: 'Sun–Thu · 9:00 AM – 3:00 PM',
      location: 'Administration Building, Room 104',
    ),
    CampusFacility(
      name: 'Computer Labs',
      hours: 'Sat–Thu · 8:30 AM – 6:00 PM',
      location: 'Building C, 2nd floor',
    ),
    CampusFacility(
      name: 'Campus Clinic',
      hours: 'Daily · 8:00 AM – 10:00 PM',
      location: 'Near Gate 2',
    ),
  ];
}

class CampusFacility {
  const CampusFacility({
    required this.name,
    required this.hours,
    required this.location,
  });

  final String name;
  final String hours;
  final String location;
}
