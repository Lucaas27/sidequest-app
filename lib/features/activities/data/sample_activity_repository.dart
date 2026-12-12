import '../domain/activity.dart';
import '../domain/activity_query.dart';
import '../domain/activity_repository.dart';

/// Bundled sample activities for development, tests and offline use. Makes no
/// network calls; ApiActivityRepository serves live data from the Worker.
class SampleActivityRepository implements ActivityRepository {
  const SampleActivityRepository();

  static final List<Activity> _activities = [
    Activity(
      source: 'sample',
      id: 'pottery-wheel',
      title: 'Wheel-throwing pottery class',
      category: 'Craft',
      neighbourhood: 'Shoreditch',
      latitude: 51.5246,
      longitude: -0.0779,
      distanceKm: 1.9,
      duration: Duration(hours: 2),
      groupSize: 8,
      price: ActivityPrice(from: 42),
      rating: 4.8,
      statusLine: '3 spots left today',
      imageAsset: 'assets/images/pottery-wheel.jpg',
      hostName: 'Clay & Kiln Studio',
      hostUrl: 'https://example.com/clay-and-kiln',
      timeSlots: [
        TimeSlot(
          timeLabel: '10:00 AM',
          spotsLeft: 3,
          startsAt: _daysFromNow(1, 10),
        ),
        TimeSlot(
          timeLabel: '2:00 PM',
          spotsLeft: 5,
          startsAt: _daysFromNow(1, 14),
        ),
        TimeSlot(timeLabel: '11:00 AM', startsAt: _daysFromNow(2, 11)),
        TimeSlot(
          timeLabel: '4:00 PM',
          spotsLeft: 2,
          startsAt: _daysFromNow(2, 16),
        ),
      ],
      description: 'Learn to centre clay and pull up a bowl on the wheel with a small group. An instructor guides you through each step, and you leave with two pieces to be glazed and fired.',
      inclusions: [
        'Clay and tools',
        'Apron',
        'Glazing and firing of two pieces',
      ],
      skillLevel: 'Beginner',
      hostVerified: true,
    ),
    Activity(
      source: 'sample',
      id: 'listening-bar',
      title: 'Vinyl listening bar night',
      category: 'Music',
      neighbourhood: 'Soho',
      latitude: 51.5136,
      longitude: -0.1337,
      distanceKm: 1.3,
      duration: Duration(hours: 3),
      groupSize: 20,
      price: ActivityPrice(from: 15),
      rating: 4.7,
      statusLine: 'Open until 11 PM',
      imageAsset: 'assets/images/listening-bar.jpg',
      hostName: 'Groove Room',
      hostUrl: 'https://example.com/groove-room',
      timeSlots: [
        TimeSlot(timeLabel: '7:00 PM', spotsLeft: 12),
        TimeSlot(timeLabel: '9:00 PM', spotsLeft: 6),
      ],
      description: 'Settle in for a night of full albums played start to finish on a hi-fi system. Request a record, grab a drink and listen with other music lovers.',
      inclusions: [
        'Welcome drink',
        'Seat in the listening room',
        'Request a record',
      ],
      skillLevel: 'All levels',
      hostVerified: true,
    ),
    Activity(
      source: 'sample',
      id: 'pour-over',
      title: 'Pour-over coffee workshop',
      category: 'Food and drink',
      neighbourhood: 'Covent Garden',
      latitude: 51.5117,
      longitude: -0.1240,
      distanceKm: 3.4,
      duration: Duration(minutes: 90),
      groupSize: 10,
      price: ActivityPrice(from: 28),
      rating: 4.6,
      statusLine: '5 spots left today',
      imageAsset: 'assets/images/pour-over.jpg',
      hostName: 'Slow Pour Collective',
      hostUrl: 'https://example.com/slow-pour',
      timeSlots: [
        TimeSlot(timeLabel: '9:30 AM', spotsLeft: 5),
        TimeSlot(timeLabel: '11:30 AM', spotsLeft: 2),
      ],
      description: 'Taste three single-origin beans and learn how grind, water temperature and pouring change the cup. You will brew your own by the end.',
      inclusions: [
        'Coffee tasting flight',
        'Brewing equipment',
        'Bag of beans to take home',
      ],
      skillLevel: 'All levels',
      hostVerified: false,
    ),
    Activity(
      source: 'sample',
      id: 'lake-kayak',
      title: 'Sunrise lake kayak paddle',
      category: 'Outdoors',
      neighbourhood: 'Kensington',
      latitude: 51.5049,
      longitude: -0.1585,
      distanceKm: 7.4,
      duration: Duration(hours: 2, minutes: 30),
      groupSize: 6,
      price: ActivityPrice(from: 55),
      rating: 4.9,
      statusLine: 'Starts at 6:30 AM',
      imageAsset: 'assets/images/lake-kayaks.jpg',
      hostName: 'Bay Paddle Co.',
      hostUrl: 'https://example.com/bay-paddle',
      timeSlots: [TimeSlot(timeLabel: '6:30 AM', spotsLeft: 4)],
      description: 'Paddle out as the sun comes up with a small guided group. Expect calm water, birdlife and a short stop to take in the view.',
      inclusions: [
        'Kayak and paddle',
        'Life jacket',
        'Safety briefing and guide',
      ],
      skillLevel: 'Some experience',
      hostVerified: true,
    ),
    Activity(
      source: 'sample',
      id: 'rooftop-jazz',
      title: 'Rooftop jazz night',
      category: 'Music',
      neighbourhood: 'South Bank',
      kind: ActivityKind.event,
      venue: 'Rooftop Terrace, South Bank',
      startsAt: _nextSaturdayAt(20),
      endsAt: _nextSaturdayAt(23),
      latitude: 51.5055,
      longitude: -0.1160,
      distanceKm: 5.5,
      price: ActivityPrice(from: 25),
      rating: 4.5,
      hostName: 'Bay Jazz Society',
      hostUrl: 'https://example.com/bay-jazz',
      description: 'A live quartet plays standards and originals on an open-air terrace with views of the bay. Doors open half an hour before the first set.',
    ),
    Activity(
      source: 'sample',
      id: 'corner-bean-cafe',
      title: 'Corner Bean café',
      category: 'Food and drink',
      neighbourhood: 'Camden',
      kind: ActivityKind.place,
      openingHours: OpeningHours([
        for (var day = 1; day <= 6; day++)
          OpeningPeriod(
            weekday: day,
            opensAtMinutes: 8 * 60,
            closesAtMinutes: 22 * 60,
          ),
        OpeningPeriod(
          weekday: 7,
          opensAtMinutes: 9 * 60,
          closesAtMinutes: 18 * 60,
        ),
      ]),
      latitude: 51.5390,
      longitude: -0.1426,
      distanceKm: 4.3,
      price: ActivityPrice.unknown(),
      rating: 4.4,
      hostName: 'Corner Bean',
      hostUrl: 'https://example.com/corner-bean',
      description: 'A neighbourhood café with a quiet back room, good espresso and a shelf of board games to borrow while you stay.',
    ),
  ];

  static DateTime _daysFromNow(int days, int hour) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + days, hour);
  }

  /// The coming Saturday (a week away when today is Saturday) at [hour].
  static DateTime _nextSaturdayAt(int hour) {
    final now = DateTime.now();
    final ahead = (DateTime.saturday - now.weekday) % 7;
    return DateTime(
      now.year,
      now.month,
      now.day + (ahead == 0 ? 7 : ahead),
      hour,
    );
  }

  @override
  Future<List<Activity>> getActivities() async => _activities;

  @override
  Future<List<Activity>> search(ActivityQuery query) async => [
    for (final activity in _activities)
      if (query.matches(
        query.location == null ? activity : activity.fromPoint(query.location!),
      ))
        query.location == null ? activity : activity.fromPoint(query.location!),
  ];

  @override
  Future<Activity?> getActivity(String id) async {
    for (final activity in _activities) {
      if (activity.id == id) return activity;
    }
    return null;
  }
}
