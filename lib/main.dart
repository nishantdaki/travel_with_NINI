import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

const ink = Color(0xFF1F2D3D);
const leaf = Color(0xFF39778A);
const citrus = Color(0xFFF07855);
const brandBlue = Color(0xFF168DF3);
const paper = Color(0xFFF5F7F8);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NiniTravelApp());
}

class NiniTravelApp extends StatelessWidget {
  const NiniTravelApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NINI Travel',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: paper,
          colorScheme: ColorScheme.fromSeed(
            seedColor: brandBlue,
            primary: brandBlue,
            secondary: citrus,
            surface: Colors.white,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: paper,
            foregroundColor: ink,
            surfaceTintColor: Colors.transparent,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        home: const AppSplashScreen(),
      );
}

class AppSplashScreen extends StatefulWidget {
  const AppSplashScreen({super.key});

  @override
  State<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends State<AppSplashScreen> {
  @override
  void initState() {
    super.initState();
    _openHome();
  }

  Future<void> _openHome() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    await ReminderService.initialize();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => const TripsHomePage()),
    );
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Image(
              image: AssetImage('assets/nini_travel_logo.png'),
              fit: BoxFit.contain,
              width: 300,
            ),
          ),
        ),
      );
}

class Trip {
  Trip({
    required this.id,
    required this.name,
    required this.destination,
    required this.kind,
    required this.start,
    required this.end,
    required this.days,
    this.isActive = false,
    List<String>? destinations,
    this.budgetAmount,
    this.currencyCode = 'USD',
  }) : destinations = destinations ?? [];

  final String id;
  String name;
  String destination;
  String kind;
  DateTime start;
  DateTime end;
  List<TripDay> days;
  bool isActive;
  List<String> destinations;
  double? budgetAmount;
  String currencyCode;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'destination': destination,
        'kind': kind,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'isActive': isActive,
        'destinations': destinations,
        'budgetAmount': budgetAmount,
        'currencyCode': currencyCode,
        'days': days.map((day) => day.toJson()).toList(),
      };

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
        id: json['id'] as String? ?? 'default-trip',
        name: json['name'] as String,
        destination: json['destination'] as String,
        kind: json['kind'] as String,
        start: DateTime.parse(json['start'] as String),
        end: DateTime.parse(json['end'] as String),
        isActive: json['isActive'] as bool? ?? false,
        destinations: ((json['destinations'] as List<dynamic>?) ?? [])
          .whereType<String>()
          .toList(),
        budgetAmount: (json['budgetAmount'] as num?)?.toDouble(),
        currencyCode: json['currencyCode'] as String? ?? 'USD',
        days: (json['days'] as List<dynamic>)
            .map((item) => TripDay.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

class TripDay {
  TripDay({
    required this.date,
    this.title = '',
    this.hotelName = '',
    this.hotelAddress = '',
    this.hotelMapsUrl = '',
    this.distance = '',
    this.travelTime = '',
    this.journey = '',
    this.journeyFrom = '',
    this.journeyTo = '',
    this.journeyMapsUrl = '',
    this.wakeUp,
    List<Spot>? spots,
    List<Booking>? bookings,
  })  : spots = spots ?? [],
        bookings = bookings ?? [];

  DateTime date;
  String title;
  String hotelName;
  String hotelAddress;
  String hotelMapsUrl;
  String distance;
  String travelTime;
  String journey;
  String journeyFrom;
  String journeyTo;
  String journeyMapsUrl;
  DateTime? wakeUp;
  List<Spot> spots;
  List<Booking> bookings;

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'title': title,
        'hotelName': hotelName,
        'hotelAddress': hotelAddress,
        'hotelMapsUrl': hotelMapsUrl,
        'distance': distance,
        'travelTime': travelTime,
        'journey': journey,
        'journeyFrom': journeyFrom,
        'journeyTo': journeyTo,
        'journeyMapsUrl': journeyMapsUrl,
        'wakeUp': wakeUp?.toIso8601String(),
        'spots': spots.map((spot) => spot.toJson()).toList(),
        'bookings': bookings.map((booking) => booking.toJson()).toList(),
      };

  factory TripDay.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['date'] as String);
    final journey = json['journey'] as String? ?? '';
    return TripDay(
      date: date,
      title: json['title'] as String? ?? '',
      hotelName: json['hotelName'] as String? ?? '',
      hotelAddress: json['hotelAddress'] as String? ?? '',
      hotelMapsUrl: json['hotelMapsUrl'] as String? ?? '',
      distance: json['distance'] as String? ?? _distanceFromJourney(journey),
      travelTime: json['travelTime'] as String? ?? _travelTimeFromJourney(journey),
      journey: journey,
      journeyFrom: json['journeyFrom'] as String? ?? '',
      journeyTo: json['journeyTo'] as String? ?? '',
      journeyMapsUrl: json['journeyMapsUrl'] as String? ?? '',
      wakeUp: _parseDayTime(json['wakeUp'], date),
      spots: ((json['spots'] as List<dynamic>?) ?? [])
          .map((item) => Spot.fromJson(item as Map<String, dynamic>))
          .toList(),
      bookings: ((json['bookings'] as List<dynamic>?) ?? [])
          .map((item) => Booking.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class Spot {
  Spot({required this.name, this.address = '', this.mapsUrl = '', this.note = ''});

  String name;
  String address;
  String mapsUrl;
  String note;

  Map<String, dynamic> toJson() => {
        'name': name,
        'address': address,
        'mapsUrl': mapsUrl,
        'note': note,
      };

  factory Spot.fromJson(Map<String, dynamic> json) => Spot(
        name: json['name'] as String,
        address: json['address'] as String? ?? '',
        mapsUrl: json['mapsUrl'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );
}

class Booking {
  Booking({
    required this.name,
    this.reference = '',
    this.amount = '',
    this.paymentDue,
    this.note = '',
  });

  String name;
  String reference;
  String amount;
  DateTime? paymentDue;
  String note;

  Map<String, dynamic> toJson() => {
        'name': name,
        'reference': reference,
        'amount': amount,
        'paymentDue': paymentDue?.toIso8601String(),
        'note': note,
      };

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
        name: json['name'] as String,
        reference: json['reference'] as String? ?? '',
        amount: json['amount'] as String? ?? '',
        paymentDue: json['paymentDue'] == null
            ? null
            : DateTime.parse(json['paymentDue'] as String),
        note: json['note'] as String? ?? '',
      );
}

class TripStore {
  static const _key = 'nini_trips_v1';

  static Future<List<Trip>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(_key);
    if (stored == null) return _loadDefaultTrip();
    try {
      final trips = (jsonDecode(stored) as List<dynamic>)
          .map((item) => Trip.fromJson(item as Map<String, dynamic>))
          .toList();
        if (trips.isEmpty) return await _loadDefaultTrip();
        return trips;
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  static Future<List<Trip>> _loadDefaultTrip() async {
    try {
      final source = await rootBundle.loadString('assets/default_trip.json');
      final trip = Trip.fromJson(jsonDecode(source) as Map<String, dynamic>);
      final trips = [trip];
      await save(trips);
      return trips;
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  static Future<void> save(List<Trip> trips) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _key,
      jsonEncode(trips.map((trip) => trip.toJson()).toList()),
    );
    await ReminderService.refresh(trips);
  }
}

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    if (kIsWeb) return;
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  static Future<void> refresh(List<Trip> trips) async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
    for (final trip in trips) {
      for (var index = 0; index < trip.days.length; index++) {
        final day = trip.days[index];
        if (day.wakeUp != null && day.wakeUp!.isAfter(DateTime.now())) {
          await _schedule(
            day.wakeUp!,
            '${trip.id}_wake_$index'.hashCode,
            'Wake-up reminder',
            '${trip.name}: ${day.title.isEmpty ? 'Day ${index + 1}' : day.title}',
          );
        }
        for (var bookingIndex = 0;
            bookingIndex < day.bookings.length;
            bookingIndex++) {
          final booking = day.bookings[bookingIndex];
          if (booking.paymentDue != null &&
              booking.paymentDue!.isAfter(DateTime.now())) {
            await _schedule(
              booking.paymentDue!,
              '${trip.id}_payment_${index}_$bookingIndex'.hashCode,
              'Payment due',
              '${booking.name} · ${trip.name}',
            );
          }
        }
      }
    }
  }

  static Future<void> _schedule(
    DateTime date,
    int id,
    String title,
    String body,
  ) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(date, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'travel_reminders',
          'Travel reminders',
          channelDescription: 'Wake-up and booking payment reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}

class TripsHomePage extends StatefulWidget {
  const TripsHomePage({super.key});

  @override
  State<TripsHomePage> createState() => _TripsHomePageState();
}

class _TripsHomePageState extends State<TripsHomePage> {
  List<Trip> _trips = [];
  bool _loading = true;
  int _selectedTab = 0;
  String _selectedKind = 'All';

  static const _tripKinds = ['All', 'Road trip', 'Honeymoon', 'Tour', 'Other'];

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    final trips = await TripStore.load();
    if (!mounted) return;
    Trip? activeTrip;
    for (final trip in trips) {
      if (trip.isActive) {
        activeTrip ??= trip;
        if (!identical(activeTrip, trip)) trip.isActive = false;
      }
    }
    var selectedByDate = false;
    if (activeTrip == null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      for (final trip in trips) {
        final start = DateTime(trip.start.year, trip.start.month, trip.start.day);
        final end = DateTime(trip.end.year, trip.end.month, trip.end.day);
        if (!today.isBefore(start) && !today.isAfter(end)) {
          activeTrip = trip;
          trip.isActive = true;
          selectedByDate = true;
          break;
        }
      }
    }
    trips.sort((a, b) => (b.isActive ? 1 : 0).compareTo(a.isActive ? 1 : 0));
    setState(() {
      _trips = trips;
      _loading = false;
    });
    if (selectedByDate) {
      await TripStore.save(trips);
    } else {
      await ReminderService.refresh(trips);
    }
    final tripToOpen = activeTrip;
    if (tripToOpen != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openTrip(tripToOpen);
      });
    }
  }

  Future<void> _save() async => TripStore.save(_trips);

  Future<void> _addTrip() async {
    final trip = await Navigator.of(context).push<Trip>(
      MaterialPageRoute(builder: (_) => const TripFormPage()),
    );
    if (trip == null) return;
    setState(() => _trips.insert(0, trip));
    await _save();
  }

  Future<void> _openTrip(Trip trip) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TripDetailPage(
          trip: trip,
          onChanged: () {
            setState(() {});
            _save();
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _activateTrip(Trip selectedTrip) async {
    setState(() {
      for (final trip in _trips) {
        trip.isActive = identical(trip, selectedTrip);
      }
    });
    await _save();
    if (mounted) await _openTrip(selectedTrip);
  }

  Future<void> _deleteTrip(Trip trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: Text('“${trip.name}” and its itinerary will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep trip'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _trips.remove(trip));
    await _save();
  }

  Widget _buildTripsView() {
    if (_trips.isEmpty) return _EmptyTrips(onAdd: _addTrip);
    final visibleTrips = _selectedKind == 'All'
        ? _trips
        : _trips.where((trip) => trip.kind == _selectedKind).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Text("LET'S TRAVEL", style: _eyebrow.copyWith(color: citrus)),
        const SizedBox(height: 8),
        Text('Where to next?', style: _heading),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _tripKinds.map((kind) {
              final selected = _selectedKind == kind;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(kind),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: citrus,
                  backgroundColor: Colors.white,
                  side: BorderSide.none,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _selectedKind = kind),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        if (visibleTrips.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(child: Text('No trips in this category yet.')),
          )
        else
          ...visibleTrips.map(
            (trip) => _TripCard(
              trip: trip,
              onTap: () => _openTrip(trip),
              onActivate: () => _activateTrip(trip),
              onDelete: () => _deleteTrip(trip),
            ),
          ),
      ],
    );
  }

  Widget _buildItineraryView() {
    final entries = _trips
        .expand((trip) => trip.days.map((day) => (trip, day)))
        .toList()
      ..sort((a, b) => a.$2.date.compareTo(b.$2.date));

    if (entries.isEmpty) {
      return const Center(child: Text('Your day plans will appear here.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Text('ON THE ROAD', style: _eyebrow.copyWith(color: citrus)),
        const SizedBox(height: 8),
        Text('Your itinerary', style: _heading),
        const SizedBox(height: 20),
        ...entries.map((entry) {
          final trip = entry.$1;
          final day = entry.$2;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 8),
                child: Text('${trip.name}  ·  ${trip.destination}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
              _DayCard(
                index: trip.days.indexOf(day),
                day: day,
                onTap: () => _openTrip(trip),
                onMaps: () => _openMaps(
                  day.journeyMapsUrl,
                  day.journeyTo.isNotEmpty
                      ? day.journeyTo
                      : day.hotelAddress.isNotEmpty
                          ? day.hotelAddress
                          : trip.destination,
                  directions: true,
                  origin: day.journeyFrom,
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildBookingsView() {
    final entries = <({Trip trip, TripDay day, Booking booking})>[];
    for (final trip in _trips) {
      for (final day in trip.days) {
        for (final booking in day.bookings) {
          entries.add((trip: trip, day: day, booking: booking));
        }
      }
    }
    entries.sort((a, b) => (a.booking.paymentDue ?? a.day.date)
        .compareTo(b.booking.paymentDue ?? b.day.date));

    if (entries.isEmpty) {
      return const Center(child: Text('Bookings will appear here when added to a day.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Text('TRAVEL DETAILS', style: _eyebrow.copyWith(color: citrus)),
        const SizedBox(height: 8),
        Text('Bookings', style: _heading),
        const SizedBox(height: 14),
        ...entries.map((entry) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              child: ListTile(
                leading: const Icon(Icons.confirmation_number_outlined,
                    color: citrus),
                title: Text(entry.booking.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${entry.trip.name}  ·  ${_formatDate(entry.day.date)}'
                  '${entry.booking.paymentDue == null ? '' : '  ·  Due ${_formatDate(entry.booking.paymentDue!)}'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: entry.booking.amount.isEmpty
                    ? const Icon(Icons.chevron_right)
                    : Text(entry.booking.amount,
                        style: const TextStyle(
                            color: ink, fontWeight: FontWeight.w700)),
                onTap: () => _openTrip(entry.trip),
              ),
            )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(
            ['NINI / TRAVEL', 'ITINERARY', 'BOOKINGS'][_selectedTab],
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          actions: [
            if (_selectedTab == 0)
              IconButton(
                tooltip: 'Add trip',
                onPressed: _addTrip,
                icon: const Icon(Icons.add),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : switch (_selectedTab) {
                0 => _buildTripsView(),
                1 => _buildItineraryView(),
                _ => _buildBookingsView(),
              },
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) => setState(() => _selectedTab = index),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Trips'),
            NavigationDestination(
                icon: Icon(Icons.route_outlined),
                selectedIcon: Icon(Icons.route),
                label: 'Itinerary'),
            NavigationDestination(
                icon: Icon(Icons.confirmation_number_outlined),
                selectedIcon: Icon(Icons.confirmation_number),
                label: 'Bookings'),
          ],
        ),
        floatingActionButton: _selectedTab != 0 || _trips.isEmpty || _loading
            ? null
            : FloatingActionButton.extended(
                onPressed: _addTrip,
                icon: const Icon(Icons.add),
                label: const Text('New trip'),
              ),
      );
}

const _eyebrow = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 0,
);
const _heading = TextStyle(
  color: ink,
  fontSize: 30,
  fontWeight: FontWeight.w800,
  height: 1.05,
);

class _EmptyTrips extends StatelessWidget {
  const _EmptyTrips({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 300,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=1200&q=85',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFFDCE9E9),
                    child: const Icon(Icons.landscape_outlined,
                        size: 52, color: leaf),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xC9000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: 22,
                  right: 22,
                  bottom: 24,
                  child: Text('A little further,\na little freer.',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          height: 1.05)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR NEXT JOURNEY',
                    style: _eyebrow.copyWith(color: citrus)),
                const SizedBox(height: 8),
                Text('Where will you go?',
                    style: _heading.copyWith(fontSize: 25)),
                const SizedBox(height: 8),
                const Text('Start with a destination. The details can follow.',
                    style: TextStyle(color: Colors.black54)),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add),
                    label: const Text('Create your first trip'),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.onTap,
    required this.onActivate,
    required this.onDelete,
  });

  final Trip trip;
  final VoidCallback onTap;
  final VoidCallback onActivate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final coverHeight = trip.isActive ? 190.0 : 152.0;
    final route = [trip.destination, ...trip.destinations]
        .where((place) => place.trim().isNotEmpty)
        .join('  ·  ');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            child: SizedBox(
              height: coverHeight,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    _coverImageForTrip(trip),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFDCE9E9),
                      child: const Icon(Icons.landscape_outlined,
                          size: 44, color: leaf),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xC9000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: _PhotoLabel(
                      text: trip.isActive ? 'ACTIVE NOW' : trip.kind.toUpperCase(),
                      background: trip.isActive ? citrus : Colors.white,
                      foreground: trip.isActive ? Colors.white : ink,
                    ),
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 17,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(route.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(trip.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TripMeta(
                        icon: Icons.calendar_today_outlined,
                        text: '${_formatDate(trip.start)} – ${_formatDate(trip.end)}',
                      ),
                      _TripMeta(
                        icon: Icons.route_outlined,
                        text: '${trip.days.length} days',
                      ),
                      if (trip.budgetAmount != null)
                        _TripMeta(
                          icon: Icons.account_balance_wallet_outlined,
                          text: _money(trip.budgetAmount!, trip.currencyCode),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'activate') onActivate();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'activate',
                      child: Text(trip.isActive ? 'Open active trip' : 'Set as active trip'),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Delete trip')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoLabel extends StatelessWidget {
  const _PhotoLabel({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(text,
            style: TextStyle(
                color: foreground, fontSize: 9, fontWeight: FontWeight.w800)),
      );
}

class _TripMeta extends StatelessWidget {
  const _TripMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: leaf),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      );
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: citrus, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _eyebrow.copyWith(color: leaf)),
                const SizedBox(height: 3),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: ink, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      );
}

class _RouteStop extends StatelessWidget {
  const _RouteStop({required this.place});

  final String place;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFE9F1F2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.place_outlined, color: leaf, size: 15),
            const SizedBox(width: 5),
            Flexible(
              child: Text(place,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: ink, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

class TripFormPage extends StatefulWidget {
  const TripFormPage({super.key, this.trip});
  final Trip? trip;

  @override
  State<TripFormPage> createState() => _TripFormPageState();
}

class _TripFormPageState extends State<TripFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _destination;
  late final TextEditingController _stops;
  late final TextEditingController _budget;
  late String _kind;
  late String _currencyCode;
  late DateTime _start;
  late DateTime _end;

  static const _kinds = ['Road trip', 'Honeymoon', 'Tour', 'Other'];
  static const _currencies = ['USD', 'EUR', 'GBP', 'INR', 'CAD', 'AUD'];

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    _name = TextEditingController(text: trip?.name ?? '');
    _destination = TextEditingController(text: trip?.destination ?? '');
    _stops = TextEditingController(text: trip?.destinations.join(', ') ?? '');
    _budget = TextEditingController(
      text: trip?.budgetAmount?.toStringAsFixed(0) ?? '');
    _kind = trip?.kind ?? _kinds.first;
    _currencyCode = trip?.currencyCode ?? _currencies.first;
    if (!_currencies.contains(_currencyCode)) _currencyCode = _currencies.first;
    _start = trip?.start ?? DateTime.now();
    _end = trip?.end ?? DateTime.now().add(const Duration(days: 2));
  }

  @override
  void dispose() {
    _name.dispose();
    _destination.dispose();
    _stops.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    setState(() {
      if (start) {
        _start = DateTime(selected.year, selected.month, selected.day);
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = DateTime(selected.year, selected.month, selected.day);
        if (_end.isBefore(_start)) _start = _end;
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final days = widget.trip?.days ??
        List.generate(
          _end.difference(_start).inDays + 1,
          (index) => TripDay(date: _start.add(Duration(days: index))),
        );
    final trip = Trip(
      id: widget.trip?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _name.text.trim(),
      destination: _destination.text.trim(),
      kind: _kind,
      start: _start,
      end: _end,
      days: days,
        destinations: _stops.text
          .split(',')
          .map((place) => place.trim())
          .where((place) => place.isNotEmpty)
          .toSet()
          .toList(),
        budgetAmount: double.tryParse(_budget.text.trim()),
        currencyCode: _currencyCode,
    );
    Navigator.pop(context, trip);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.trip == null ? 'New trip' : 'Edit trip')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Set the scene', style: _heading.copyWith(fontSize: 26)),
              const SizedBox(height: 22),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Trip name'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _destination,
                decoration: const InputDecoration(labelText: 'Main destination'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _stops,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Other stops',
                  hintText: 'Add places separated by commas',
                  prefixIcon: Icon(Icons.alt_route_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Trip type'),
                items: _kinds
                    .map((kind) => DropdownMenuItem(value: kind, child: Text(kind)))
                    .toList(),
                onChanged: (value) => setState(() => _kind = value ?? _kind),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 116,
                    child: DropdownButtonFormField<String>(
                      initialValue: _currencyCode,
                      decoration: const InputDecoration(labelText: 'Currency'),
                      items: _currencies
                          .map((code) => DropdownMenuItem(
                              value: code, child: Text(code)))
                          .toList(),
                      onChanged: (value) => setState(
                          () => _currencyCode = value ?? _currencyCode),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _budget,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Trip budget',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        return double.tryParse(value.trim()) == null
                            ? 'Enter a number'
                            : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _DateField(label: 'Start date', value: _formatDate(_start), onTap: () => _pickDate(start: true)),
              const SizedBox(height: 12),
              _DateField(label: 'End date', value: _formatDate(_end), onTap: () => _pickDate(start: false)),
              const SizedBox(height: 24),
              FilledButton(onPressed: _submit, child: const Text('Save trip')),
            ],
          ),
        ),
      );
}

class TripDetailPage extends StatefulWidget {
  const TripDetailPage({
    super.key,
    required this.trip,
    required this.onChanged,
  });

  final Trip trip;
  final VoidCallback onChanged;

  @override
  State<TripDetailPage> createState() => _TripDetailPageState();
}

class _TripDetailPageState extends State<TripDetailPage> {
  Future<void> _editTrip() async {
    final updated = await Navigator.of(context).push<Trip>(
      MaterialPageRoute(builder: (_) => TripFormPage(trip: widget.trip)),
    );
    if (updated == null) return;
    widget.trip
      ..name = updated.name
      ..destination = updated.destination
      ..kind = updated.kind
      ..start = updated.start
      ..end = updated.end
      ..destinations = List.of(updated.destinations)
      ..budgetAmount = updated.budgetAmount
      ..currencyCode = updated.currencyCode;
    _changed();
  }

  void _changed() {
    setState(() {});
    widget.onChanged();
  }

  Future<void> _editDay(int index) async {
    final updated = await Navigator.of(context).push<TripDay>(
      MaterialPageRoute(
        builder: (_) => DayFormPage(day: widget.trip.days[index], index: index),
      ),
    );
    if (updated == null) return;
    widget.trip.days[index] = updated;
    widget.trip.days.sort((a, b) => a.date.compareTo(b.date));
    _changed();
  }

  Future<void> _addDay() async {
    final nextDate = widget.trip.days.isEmpty
        ? widget.trip.start
        : widget.trip.days.last.date.add(const Duration(days: 1));
    final day = await Navigator.of(context).push<TripDay>(
      MaterialPageRoute(
        builder: (_) => DayFormPage(
          day: TripDay(date: nextDate),
          index: widget.trip.days.length,
        ),
      ),
    );
    if (day == null) return;
    widget.trip.days.add(day);
    widget.trip.days.sort((a, b) => a.date.compareTo(b.date));
    _changed();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.trip.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(tooltip: 'Edit trip', onPressed: _editTrip, icon: const Icon(Icons.edit_outlined)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 100),
          children: [
            SizedBox(
              height: 245,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    _coverImageForTrip(widget.trip),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFDCE9E9),
                      child: const Icon(Icons.landscape_outlined,
                          size: 52, color: leaf),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xD9000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.trip.destination.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(widget.trip.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 29,
                                fontWeight: FontWeight.w800,
                                height: 1.05)),
                        const SizedBox(height: 7),
                        Text(
                          '${_formatDate(widget.trip.start)} – ${_formatDate(widget.trip.end)}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 18,
                    child: _PhotoLabel(
                      text: widget.trip.isActive
                          ? 'ACTIVE JOURNEY'
                          : widget.trip.kind.toUpperCase(),
                      background: widget.trip.isActive ? citrus : Colors.white,
                      foreground: widget.trip.isActive ? Colors.white : ink,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryMetric(
                          icon: Icons.route_outlined,
                          label: 'DURATION',
                          value: '${widget.trip.days.length} days',
                        ),
                      ),
                      if (widget.trip.budgetAmount != null)
                        Expanded(
                          child: _SummaryMetric(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'TRIP BUDGET',
                            value: _money(widget.trip.budgetAmount!, widget.trip.currencyCode),
                          ),
                        ),
                    ],
                  ),
                  if (widget.trip.destinations.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text('YOUR ROUTE', style: _eyebrow.copyWith(color: citrus)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        widget.trip.destination,
                        ...widget.trip.destinations,
                      ].map((place) => _RouteStop(place: place)).toList(),
                    ),
                  ],
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Day by day',
                            style: _heading.copyWith(fontSize: 23)),
                      ),
                      Text('${widget.trip.days.length} PLANNED',
                          style: _eyebrow.copyWith(color: leaf)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...widget.trip.days.asMap().entries.map((entry) => _DayCard(
                  index: entry.key,
                  day: entry.value,
                  onTap: () => _editDay(entry.key),
                  onMaps: () => _openMaps(
                    entry.value.journeyMapsUrl,
                    entry.value.journeyTo.isNotEmpty
                        ? entry.value.journeyTo
                        : entry.value.hotelAddress.isNotEmpty
                            ? entry.value.hotelAddress
                            : widget.trip.destination,
                    directions: true,
                    origin: entry.value.journeyFrom,
                  ),
                  )),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addDay,
          icon: const Icon(Icons.add),
          label: const Text('Add day'),
        ),
      );
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.index,
    required this.day,
    required this.onTap,
    required this.onMaps,
  });

  final int index;
  final TripDay day;
  final VoidCallback onTap;
  final VoidCallback onMaps;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 14),
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('DAY ${index + 1}  ·  ${_formatDate(day.date).toUpperCase()}',
                          style: _eyebrow.copyWith(color: leaf)),
                      const SizedBox(height: 5),
                      Text(day.title.isEmpty ? 'Add a day plan' : day.title,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Open road journey in Maps',
                    onPressed: onMaps,
                    icon: const Icon(Icons.directions_outlined, color: leaf),
                  ),
                ]),
                if (day.hotelName.isNotEmpty) ...[
                  const Divider(height: 22),
                  _InfoLine(
                    icon: Icons.hotel_outlined,
                    title: day.hotelName,
                    subtitle: day.hotelAddress,
                    onTap: () => _openMaps(
                      day.hotelMapsUrl,
                      day.hotelAddress.isNotEmpty
                          ? day.hotelAddress
                          : day.hotelName,
                    ),
                  ),
                ],
                if (day.journeyFrom.isNotEmpty ||
                    day.journeyTo.isNotEmpty ||
                    day.journey.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _InfoLine(
                    icon: Icons.route_outlined,
                    title: day.journeyFrom.isNotEmpty || day.journeyTo.isNotEmpty
                        ? '${day.journeyFrom.isEmpty ? 'Start' : day.journeyFrom} → ${day.journeyTo.isEmpty ? 'Destination' : day.journeyTo}'
                        : day.journey,
                    subtitle: _journeySummary(day.journey),
                  ),
                ],
                if (day.distance.isNotEmpty || day.travelTime.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if (day.distance.isNotEmpty)
                        _TripMeta(
                          icon: Icons.straighten,
                          text: 'Distance · ${day.distance}',
                        ),
                      if (day.travelTime.isNotEmpty)
                        _TripMeta(
                          icon: Icons.schedule_outlined,
                          text: 'Drive · ${day.travelTime}',
                        ),
                    ],
                  ),
                ],
                if (day.wakeUp != null) ...[
                  const SizedBox(height: 12),
                  _InfoLine(icon: Icons.alarm_outlined, title: 'Wake-up ${_time(day.wakeUp!)}'),
                ],
                if (day.spots.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _InfoLine(icon: Icons.place_outlined, title: '${day.spots.length} places to visit'),
                ],
                if (day.bookings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _InfoLine(icon: Icons.confirmation_number_outlined, title: '${day.bookings.length} booking${day.bookings.length == 1 ? '' : 's'}'),
                ],
              ],
            ),
          ),
        ),
      );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: leaf),
          const SizedBox(width: 9),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (subtitle.isNotEmpty)
                Text(subtitle, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ]),
          ),
        ],
      ));
}

class DayFormPage extends StatefulWidget {
  const DayFormPage({super.key, required this.day, required this.index});
  final TripDay day;
  final int index;

  @override
  State<DayFormPage> createState() => _DayFormPageState();
}

class _DayFormPageState extends State<DayFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _hotel;
  late final TextEditingController _hotelAddress;
  late final TextEditingController _hotelMaps;
  late final TextEditingController _distance;
  late final TextEditingController _travelTime;
  late final TextEditingController _journey;
  late final TextEditingController _journeyFrom;
  late final TextEditingController _journeyTo;
  late final TextEditingController _journeyMaps;
  late DateTime _date;
  DateTime? _wakeUp;
  late List<Spot> _spots;
  late List<Booking> _bookings;

  @override
  void initState() {
    super.initState();
    final day = widget.day;
    _title = TextEditingController(text: day.title);
    _hotel = TextEditingController(text: day.hotelName);
    _hotelAddress = TextEditingController(text: day.hotelAddress);
    _hotelMaps = TextEditingController(text: day.hotelMapsUrl);
    _distance = TextEditingController(text: day.distance);
    _travelTime = TextEditingController(text: day.travelTime);
    _journey = TextEditingController(text: day.journey);
    _journeyFrom = TextEditingController(text: day.journeyFrom);
    _journeyTo = TextEditingController(text: day.journeyTo);
    _journeyMaps = TextEditingController(text: day.journeyMapsUrl);
    _date = day.date;
    _wakeUp = day.wakeUp;
    _spots = List.of(day.spots);
    _bookings = List.of(day.bookings);
  }

  @override
  void dispose() {
    _title.dispose();
    _hotel.dispose();
    _hotelAddress.dispose();
    _hotelMaps.dispose();
    _distance.dispose();
    _travelTime.dispose();
    _journey.dispose();
    _journeyFrom.dispose();
    _journeyTo.dispose();
    _journeyMaps.dispose();
    super.dispose();
  }

  Future<void> _pickDayDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (value != null) {
      setState(() {
        _date = value;
        if (_wakeUp != null) {
          _wakeUp = DateTime(
            value.year,
            value.month,
            value.day,
            _wakeUp!.hour,
            _wakeUp!.minute,
          );
        }
      });
    }
  }

  Future<void> _pickWakeUp() async {
    final value = await showTimePicker(
      context: context,
      initialTime: _wakeUp == null
          ? const TimeOfDay(hour: 7, minute: 0)
          : TimeOfDay.fromDateTime(_wakeUp!),
    );
    if (value == null) return;
    setState(() => _wakeUp = DateTime(
          _date.year,
          _date.month,
          _date.day,
          value.hour,
          value.minute,
        ));
  }

  Future<void> _addSpot() async {
    final spot = await showDialog<Spot>(
      context: context,
      builder: (_) => const _SpotDialog(),
    );
    if (spot != null) setState(() => _spots.add(spot));
  }

  Future<void> _addBooking() async {
    final booking = await showDialog<Booking>(
      context: context,
      builder: (_) => const _BookingDialog(),
    );
    if (booking != null) setState(() => _bookings.add(booking));
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      TripDay(
        date: _date,
        title: _title.text.trim(),
        hotelName: _hotel.text.trim(),
        hotelAddress: _hotelAddress.text.trim(),
        hotelMapsUrl: _hotelMaps.text.trim(),
        distance: _distance.text.trim(),
        travelTime: _travelTime.text.trim(),
        journey: _journey.text.trim(),
        journeyFrom: _journeyFrom.text.trim(),
        journeyTo: _journeyTo.text.trim(),
        journeyMapsUrl: _journeyMaps.text.trim(),
        wakeUp: _wakeUp,
        spots: _spots,
        bookings: _bookings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Day ${widget.index + 1}')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text('Plan the day', style: _heading.copyWith(fontSize: 26)),
              const SizedBox(height: 20),
              _DateField(label: 'Date', value: _formatDate(_date), onTap: _pickDayDate),
              const SizedBox(height: 12),
              _textField(_title, 'Day title / plan'),
              const SizedBox(height: 18),
              _sectionTitle('HOTEL'),
              const SizedBox(height: 10),
              _textField(_hotel, 'Hotel name'),
              const SizedBox(height: 10),
              _textField(_hotelAddress, 'Hotel address or Google location'),
              const SizedBox(height: 10),
              _textField(_hotelMaps, 'Hotel Google Maps link (optional)'),
              const SizedBox(height: 18),
              _sectionTitle('JOURNEY'),
              const SizedBox(height: 10),
              _textField(_journeyFrom, 'From location'),
              const SizedBox(height: 10),
              _textField(_journeyTo, 'To location'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _textField(_distance, 'Approx. distance')),
                  const SizedBox(width: 10),
                  Expanded(child: _textField(_travelTime, 'Drive time')),
                ],
              ),
              const SizedBox(height: 10),
              _textField(_journey, 'Route / journey notes'),
              const SizedBox(height: 10),
              _textField(_journeyMaps, 'Google Maps directions link (optional)'),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _openMaps(
                  _journeyMaps.text,
                  _journeyTo.text.isNotEmpty
                      ? _journeyTo.text
                      : _hotelAddress.text.isNotEmpty
                          ? _hotelAddress.text
                          : _journey.text,
                  directions: true,
                  origin: _journeyFrom.text,
                ),
                icon: const Icon(Icons.directions),
                label: const Text('Open road journey in Maps'),
              ),
              const SizedBox(height: 18),
              _sectionTitle('REMINDERS'),
              const SizedBox(height: 10),
              _DateField(
                label: 'Wake-up alarm',
                value: _wakeUp == null ? 'Not set' : _time(_wakeUp!),
                onTap: _pickWakeUp,
                trailing: _wakeUp == null
                    ? Icons.alarm_outlined
                    : Icons.alarm_on_outlined,
              ),
              if (_wakeUp != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() => _wakeUp = null),
                    child: const Text('Remove wake-up reminder'),
                  ),
                ),
              const SizedBox(height: 18),
              _sectionTitle('PLACES TO VISIT'),
              ..._spots.asMap().entries.map((entry) => _EditableRow(
                    icon: Icons.place_outlined,
                    title: entry.value.name,
                    subtitle: entry.value.address,
                    onDelete: () => setState(() => _spots.removeAt(entry.key)),
                    onTap: () => _openMaps(entry.value.mapsUrl, entry.value.address.isNotEmpty ? entry.value.address : entry.value.name),
                  )),
              TextButton.icon(onPressed: _addSpot, icon: const Icon(Icons.add), label: const Text('Add a place')),
              const SizedBox(height: 16),
              _sectionTitle('BOOKINGS & PAYMENTS'),
              ..._bookings.asMap().entries.map((entry) => _EditableRow(
                    icon: Icons.confirmation_number_outlined,
                    title: entry.value.name,
                    subtitle: [
                      if (entry.value.amount.isNotEmpty) entry.value.amount,
                      if (entry.value.reference.isNotEmpty) 'Ref ${entry.value.reference}',
                      if (entry.value.paymentDue != null) 'Payment ${_formatDate(entry.value.paymentDue!)}',
                    ].join(' · '),
                    onDelete: () => setState(() => _bookings.removeAt(entry.key)),
                  )),
              TextButton.icon(onPressed: _addBooking, icon: const Icon(Icons.add), label: const Text('Add booking / payment reminder')),
              const SizedBox(height: 20),
              FilledButton(onPressed: _submit, child: const Text('Save day')),
            ],
          ),
        ),
      );
}

class _SpotDialog extends StatefulWidget {
  const _SpotDialog();
  @override
  State<_SpotDialog> createState() => _SpotDialogState();
}

class _SpotDialogState extends State<_SpotDialog> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _maps = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _maps.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add a place'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _textField(_name, 'Place name'),
            const SizedBox(height: 10),
            _textField(_address, 'Address / location'),
            const SizedBox(height: 10),
            _textField(_maps, 'Google Maps link (optional)'),
            const SizedBox(height: 10),
            _textField(_note, 'Note (optional)'),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_name.text.trim().isEmpty) return;
              Navigator.pop(context, Spot(
                name: _name.text.trim(),
                address: _address.text.trim(),
                mapsUrl: _maps.text.trim(),
                note: _note.text.trim(),
              ));
            },
            child: const Text('Add place'),
          ),
        ],
      );
}

class _BookingDialog extends StatefulWidget {
  const _BookingDialog();
  @override
  State<_BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<_BookingDialog> {
  final _name = TextEditingController();
  final _reference = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime? _paymentDue;

  @override
  void dispose() {
    _name.dispose();
    _reference.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _paymentDue ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (value != null) {
      setState(() => _paymentDue = DateTime(
            value.year,
            value.month,
            value.day,
            9,
          ));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add booking'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _textField(_name, 'Booking name'),
            const SizedBox(height: 10),
            _textField(_reference, 'Confirmation / reference'),
            const SizedBox(height: 10),
            _textField(_amount, 'Amount / balance due'),
            const SizedBox(height: 10),
            _DateField(
              label: 'Advance payment due',
              value: _paymentDue == null ? 'No reminder' : _formatDate(_paymentDue!),
              onTap: _pickDueDate,
              trailing: Icons.notifications_active_outlined,
            ),
            const SizedBox(height: 10),
            _textField(_note, 'Note (optional)'),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_name.text.trim().isEmpty) return;
              Navigator.pop(context, Booking(
                name: _name.text.trim(),
                reference: _reference.text.trim(),
                amount: _amount.text.trim(),
                paymentDue: _paymentDue,
                note: _note.text.trim(),
              ));
            },
            child: const Text('Add booking'),
          ),
        ],
      );
}

class _EditableRow extends StatelessWidget {
  const _EditableRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onDelete,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: leaf),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        onTap: onTap,
        trailing: IconButton(
          tooltip: 'Remove',
          onPressed: onDelete,
          icon: const Icon(Icons.close, size: 19),
        ),
      );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.trailing = Icons.calendar_month_outlined,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData trailing;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 3),
                  Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
              Icon(trailing, color: leaf),
            ]),
          ),
        ),
      );
}

Widget _textField(TextEditingController controller, String label) => TextField(
      controller: controller,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label),
    );

Widget _sectionTitle(String title) => Text(title, style: _eyebrow.copyWith(color: leaf));

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

String _formatDate(DateTime value) => '${_month(value.month)} ${value.day}, ${value.year}';

String _distanceFromJourney(String journey) =>
  RegExp(r'~?\s*[\d,.]+\s*km', caseSensitive: false)
    .firstMatch(journey)
    ?.group(0)
    ?.trim() ??
  '';

String _travelTimeFromJourney(String journey) =>
  RegExp(
    r'~?\s*\d+\s*(?:hrs?|hours?)(?:\s+\d+\s*(?:mins?|minutes?))?|~?\s*\d+\s*(?:mins?|minutes?)',
    caseSensitive: false,
  ).firstMatch(journey)?.group(0)?.trim() ??
  '';

String _journeySummary(String journey) => journey
  .split('|')
  .map((part) => part.trim())
  .where((part) =>
    !part.toLowerCase().startsWith('distance:') &&
    !part.toLowerCase().startsWith('approx. travel time:') &&
    !RegExp(r'^~?\s*[\d,.]+\s*km\s*\(').hasMatch(part))
  .join(' | ');

DateTime? _parseDayTime(dynamic value, DateTime date) {
  if (value == null) return null;
  final text = value as String;
  final time = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text);
  if (time == null) return DateTime.parse(text);
  return DateTime(
    date.year,
    date.month,
    date.day,
    int.parse(time.group(1)!),
    int.parse(time.group(2)!),
  );
}

String _time(DateTime value) {
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${value.hour < 12 ? 'AM' : 'PM'}';
}

String _month(int month) => const [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ][month - 1];

String _money(double amount, String currencyCode) =>
    '$currencyCode ${amount.toStringAsFixed(0)}';

String _coverImageForTrip(Trip trip) {
  final locations = '${trip.destination} ${trip.destinations.join(' ')}'.toLowerCase();
  final photoId = locations.contains('uttarakhand')
      ? 'photo-1464822759023-fed622ff2c3b'
      : switch (trip.kind.toLowerCase()) {
          'road trip' => 'photo-1469854523086-cc02fe5d8800',
          'honeymoon' => 'photo-1516483638261-f4dbaf036963',
          'tour' => 'photo-1501785888041-af3ef285b470',
          _ => 'photo-1476514525535-07fb3b4ae5f1',
        };
  return 'https://images.unsplash.com/$photoId?auto=format&fit=crop&w=1200&q=85';
}

Future<void> _openMaps(
  String providedUrl,
  String query, {
  bool directions = false,
  String? origin,
}) async {
  final url = providedUrl.trim().isNotEmpty
      ? Uri.tryParse(providedUrl.trim())
      : Uri.https(
          'www.google.com',
          directions ? '/maps/dir/' : '/maps/search/',
          directions
              ? {
                'api': '1',
                'destination': query,
                if (origin != null && origin.trim().isNotEmpty)
                'origin': origin.trim(),
              }
              : {'api': '1', 'query': query},
        );
  if (url == null || !{'http', 'https'}.contains(url.scheme)) return;
  await launchUrl(url, mode: LaunchMode.externalApplication);
}