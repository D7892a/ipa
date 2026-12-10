import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const String supabaseUrl = 'https://uaaxwivqzafevvqowdrx.supabase.co';
const String supabaseAnonKey = 'sb_publishable_PJ9gxCPkXIfbpkYphPh-Wg_MYGyL59Z';
const LatLng nazariya = LatLng(31.0580, 46.2573);

List<LatLng> _nearbyCarPositions(LatLng center, int phase) {
  return List<LatLng>.generate(5, (index) {
    final angle = index * 1.26 + phase * .72;
    final radius = .0028 + (index % 3) * .0014;
    return LatLng(
      center.latitude + math.sin(angle) * radius,
      center.longitude + math.cos(angle) * radius * 1.16,
    );
  });
}

bool _supabaseInitialized = false;
bool get isSupabaseConfigured =>
    _supabaseInitialized &&
    supabaseUrl.startsWith('https://') &&
    supabaseAnonKey.length > 20;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (supabaseUrl.startsWith('https://') && supabaseAnonKey.length > 20) {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
      _supabaseInitialized = true;
    }
  } catch (_) {
    // The app remains usable with local trip and profile storage.
  }
  runApp(const WassilApp());
}

Future<void> _restoreFavorites() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString('wassil_favorites');
  if (saved == null) return;
  try {
    final rows = jsonDecode(saved) as List<dynamic>;
    final places = rows.map((row) {
      final item = Map<String, dynamic>.from(row as Map);
      return FavoritePlace(
        item['name'] as String,
        LatLng(
          (item['latitude'] as num).toDouble(),
          (item['longitude'] as num).toDouble(),
        ),
      );
    });
    if (mounted) {
      setState(() {
        _favorites
          ..clear()
          ..addAll(places);
      });
    }
  } on FormatException {
    // Ignore corrupt optional favorites and keep the built-in locations.
  } on TypeError {
    // Ignore corrupt optional favorites and keep the built-in locations.
  }
}

class WassilPalette {
  static const Color navy = Color(0xFF22313F);
  static const Color lime = Color(0xFFD9E838);
  static const Color teal = Color(0xFF1DB5B0);
  static const Color bg = Color(0xFFF4F5F0);
  static const Color blue = Color(0xFF1565C0);
  static const Color orange = Color(0xFFEF6C00);
}

class WassilApp extends StatelessWidget {
  const WassilApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'وصِل | WASSIL',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: WassilPalette.bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: WassilPalette.navy,
            primary: WassilPalette.navy,
            secondary: WassilPalette.lime,
            tertiary: WassilPalette.teal,
          ),
          fontFamily: 'Arial',
          snackBarTheme: const SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            backgroundColor: WassilPalette.navy,
          ),
        ),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: WassilSplash(),
        ),
      );
}

class WassilSplash extends StatefulWidget {
  const WassilSplash({super.key});

  @override
  State<WassilSplash> createState() => _WassilSplashState();
}

class _WassilSplashState extends State<WassilSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    _restoreFavorites();
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const CustomerHome()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WassilPalette.navy,
        body: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOut),
            child: ScaleTransition(
              scale: CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const WassilLogo(size: 112),
                  const SizedBox(height: 18),
                  const Text(
                    'وصِل | WASSIL',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'مشوارك أسهل في الناصرية',
                    style: TextStyle(color: Colors.white.withOpacity(.8)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class WassilLogo extends StatelessWidget {
  const WassilLogo({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: WassilLogoPainter()),
      );
}

class WassilLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas.save();
    canvas.scale(scale);
    final pin = Path()
      ..moveTo(50, 94)
      ..cubicTo(42, 81, 19, 57, 19, 38)
      ..cubicTo(19, 20, 33, 7, 50, 7)
      ..cubicTo(67, 7, 81, 20, 81, 38)
      ..cubicTo(81, 57, 58, 81, 50, 94)
      ..close();
    canvas.drawPath(pin, Paint()..color = WassilPalette.lime);
    canvas.drawCircle(const Offset(50, 38), 21, Paint()..color = WassilPalette.navy);
    final road = Path()
      ..moveTo(40, 54)
      ..cubicTo(58, 50, 37, 39, 54, 34)
      ..cubicTo(66, 31, 55, 24, 50, 22);
    canvas.drawPath(
      road,
      Paint()
        ..color = WassilPalette.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      road,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 20,
    this.color = Colors.white,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: color.withOpacity(.88),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: Colors.white.withOpacity(.7)),
              boxShadow: [
                BoxShadow(
                  color: WassilPalette.navy.withOpacity(.12),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: child,
          ),
        ),
      );
}

class FavoritePlace {
  const FavoritePlace(this.name, this.point);
  final String name;
  final LatLng point;
}

const List<FavoritePlace> starterFavorites = [
  FavoritePlace('البيت - المنصورية', LatLng(31.0478, 46.2578)),
  FavoritePlace('كلية مزايا', LatLng(31.0364, 46.2605)),
  FavoritePlace('الحبوبي', LatLng(31.0548, 46.2596)),
  FavoritePlace('سوق الثورة', LatLng(31.0615, 46.2640)),
  FavoritePlace('صوب الشامية', LatLng(31.0667, 46.2490)),
];

class RideClass {
  const RideClass(this.name, this.subtitle, this.icon, this.start, this.perKm);
  final String name;
  final String subtitle;
  final IconData icon;
  final int start;
  final int perKm;

  int fare(double km) => start + (perKm * km).round();
}

const List<RideClass> rideClasses = [
  RideClass('وصِل اقتصادي', 'أقل سعر وأسرع تكسي قريب', Icons.local_taxi, 1500, 700),
  RideClass('وصِل مريح', 'سيارات حديثة ومكيّفة بالكامل', Icons.airline_seat_recline_extra, 2500, 900),
  RideClass('دوام وطلاب', 'خطوط الجامعات والدوائر الحكومية', Icons.school, 1200, 600),
  RideClass('وصِل VIP', 'سيارات فارهة وموديلات حديثة', Icons.directions_car_filled, 5000, 1500),
];

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _tab = 0;
  String _name = 'زبون وصِل';
  String _phone = '';
  List<Map<String, dynamic>> _trips = [];
  Map<String, dynamic>? _activeTrip;
  bool _loadingHistory = false;

  @override
  void initState() {
    super.initState();
    _restoreLocalData();
  }

  Future<void> _restoreLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    final tripsJson = prefs.getString('wassil_trips');
    if (!mounted) return;
    setState(() {
      _name = prefs.getString('wassil_name') ?? _name;
      _phone = prefs.getString('wassil_phone') ?? _phone;
      if (tripsJson != null) {
        try {
          _trips = (jsonDecode(tripsJson) as List<dynamic>)
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
        } on FormatException {
          _trips = [];
        }
      }
      _activeTrip = _trips.cast<Map<String, dynamic>?>().firstWhere(
            (trip) => trip?['status'] == 'searching' || trip?['status'] == 'accepted',
            orElse: () => null,
          );
    });
    await _loadRemoteTrips();
  }

  Future<void> _persistTrips() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wassil_trips', jsonEncode(_trips));
  }

  Future<void> _loadRemoteTrips() async {
    if (!isSupabaseConfigured) return;
    setState(() => _loadingHistory = true);
    try {
      final rows = await Supabase.instance.client
          .from('trips')
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      if (!mounted) return;
      final remote = rows.map((row) => Map<String, dynamic>.from(row)).toList();
      final knownIds = _trips.map((trip) => trip['id']?.toString()).toSet();
      setState(() {
        _trips = [
          ..._trips,
          ...remote.where((trip) => !knownIds.contains(trip['id']?.toString())),
        ];
        _loadingHistory = false;
      });
      await _persistTrips();
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _saveProfile(String name, String phone) async {
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    if (cleanName.isEmpty || cleanPhone.isEmpty) {
      _toast('يرجى إدخال الاسم ورقم الهاتف');
      return;
    }
    try {
      if (isSupabaseConfigured) {
        final client = Supabase.instance.client;
        final existing = await client
            .from('users')
            .select('id')
            .eq('phone', _phone.isEmpty ? cleanPhone : _phone)
            .maybeSingle();
        if (existing != null) {
          await client.from('users').update({
            'name': cleanName,
            'phone': cleanPhone,
          }).eq('id', existing['id']);
        } else {
          await client.from('users').insert({
            'name': cleanName,
            'phone': cleanPhone,
          });
        }
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('wassil_name', cleanName);
      await prefs.setString('wassil_phone', cleanPhone);
      if (!mounted) return;
      setState(() {
        _name = cleanName;
        _phone = cleanPhone;
      });
      _toast('تم حفظ بياناتك بنجاح');
    } catch (_) {
      _toast('تعذّر الاتصال حالياً، تم حفظ بياناتك على هذا الجهاز');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('wassil_name', cleanName);
      await prefs.setString('wassil_phone', cleanPhone);
      if (mounted) setState(() {
        _name = cleanName;
        _phone = cleanPhone;
      });
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createTrip(Map<String, dynamic> trip) async {
    var remoteSaved = isSupabaseConfigured;
    try {
      if (isSupabaseConfigured) {
        final tripRow = <String, dynamic>{
          'pickup_area': trip['pickup_area'],
          'dropoff_area': trip['dropoff_area'],
          'fare_iqd': trip['fare_iqd'],
          'service_name': trip['service_name'],
          'status': trip['status'],
          'preferences': trip['preferences'] ?? <String>[],
        };
        if (trip['stop_area'] != null) tripRow['stop_area'] = trip['stop_area'];
        if (trip['scheduled_at'] != null) {
          tripRow['scheduled_at'] = trip['scheduled_at'];
        }
        final inserted = await Supabase.instance.client
            .from('trips')
            .insert(tripRow)
            .select('id')
            .single();
        trip['id'] = inserted['id'];
      }
    } catch (_) {
      remoteSaved = false;
      _toast('تعذّر إرسال الطلب الآن، حُفظ على جهازك');
    }
    trip['created_at'] ??= DateTime.now().toIso8601String();
    if (!mounted) return;
    setState(() {
      _trips.insert(0, trip);
      if (trip['status'] == 'scheduled') {
        _activeTrip = null;
      } else {
        _activeTrip = trip;
      }
      _tab = 0;
    });
    await _persistTrips();
    if (trip['status'] == 'scheduled') {
      _toast(remoteSaved
          ? 'تم حفظ رحلتك المجدولة'
          : 'حُفظ الموعد على جهازك، تعذّر الاتصال بقاعدة البيانات');
    }
  }

  Future<void> _reportLostItem(
    Map<String, dynamic> trip,
    String description,
  ) async {
    trip['lost_item_reports'] ??= <String>[];
    (trip['lost_item_reports'] as List).add(description);
    await _persistTrips();
    var savedRemotely = false;
    try {
      if (isSupabaseConfigured && trip['id'] != null) {
        await Supabase.instance.client
            .from('trips')
            .update({'lost_item_reports': trip['lost_item_reports']})
            .eq('id', trip['id']);
        savedRemotely = true;
      }
    } catch (_) {
      savedRemotely = false;
    }
    if (!mounted) return;
    final phone = trip['driver_phone']?.toString() ?? '07800000000';
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                savedRemotely ? Icons.check_circle_outline : Icons.info_outline,
                color: WassilPalette.teal,
                size: 38,
              ),
              const SizedBox(height: 8),
              Text(savedRemotely
                  ? 'تم إرسال بلاغ المفقودات'
                  : 'حُفظ البلاغ على جهازك، تواصل مع الكابتن'),
              const SizedBox(height: 8),
              Text(phone,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => _callLostContact(context, phone),
                icon: const Icon(Icons.call),
                label: const Text('اتصال بالكابتن'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _callLostContact(BuildContext context, String phone) async {
    try {
      final uri = Uri(scheme: 'tel', path: phone);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر بدء الاتصال من هذا الجهاز')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر بدء الاتصال من هذا الجهاز')),
        );
      }
    }
  }

  Future<void> _updateTrip(Map<String, dynamic> trip, String status) async {
    trip['status'] = status;
    if (trip['id'] != null && isSupabaseConfigured) {
      try {
        await Supabase.instance.client
            .from('trips')
            .update({'status': status})
            .eq('id', trip['id']);
      } catch (_) {
        _toast('تم تحديث حالة الرحلة على هذا الجهاز');
      }
    }
    if (!mounted) return;
    setState(() {
      _activeTrip = null;
      _trips = _trips.map((item) {
        final sameTrip = identical(item, trip) ||
            (trip['id'] != null && item['id'] == trip['id']);
        return sameTrip ? Map<String, dynamic>.from(trip) : item;
      }).toList();
    });
    await _persistTrips();
  }

  Future<void> _finishTrip(Map<String, dynamic> trip) async {
    trip['completed_at'] = DateTime.now().toIso8601String();
    await _updateTrip(trip, 'completed');
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierColor: WassilPalette.navy.withOpacity(.55),
      builder: (_) => RatingDialog(onSubmit: (rating, note) {
        _toast('شكراً لتقييمك الكابتن $rating/5');
      }),
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierColor: WassilPalette.navy.withOpacity(.55),
      builder: (_) => DigitalReceiptDialog(trip: trip),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _activeTrip == null
          ? BookingMapScreen(onBook: _createTrip)
          : TripProgressScreen(
              trip: _activeTrip!,
              onCancel: () => _updateTrip(_activeTrip!, 'cancelled'),
              onFinish: () => _finishTrip(_activeTrip!),
            ),
      TripsPage(
        trips: _trips,
        loading: _loadingHistory,
        onRefresh: _loadRemoteTrips,
        onReportLost: _reportLostItem,
      ),
      const OffersPage(),
      ProfilePage(name: _name, phone: _phone, onSave: _saveProfile),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: GlassPanel(
          padding: const EdgeInsets.symmetric(vertical: 5),
          radius: 25,
          child: NavigationBar(
            height: 66,
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedIndex: _tab,
            onDestinationSelected: (index) => setState(() => _tab = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: 'اطلب رحلة',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'رحلاتي',
              ),
              NavigationDestination(
                icon: Icon(Icons.local_offer_outlined),
                selectedIcon: Icon(Icons.local_offer),
                label: 'العروض',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'حسابي',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BookingMapScreen extends StatefulWidget {
  const BookingMapScreen({super.key, required this.onBook});
  final ValueChanged<Map<String, dynamic>> onBook;

  @override
  State<BookingMapScreen> createState() => _BookingMapScreenState();
}

enum BookingStep { pickup, dropoff, ready }

class _BookingMapScreenState extends State<BookingMapScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  final TextEditingController _couponController = TextEditingController();
  final List<FavoritePlace> _favorites = List.of(starterFavorites);
  final Set<String> _selectedPreferences = {};
  late final AnimationController _carsMotion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  Timer? _carsTimer;
  int _carsPhase = 0;
  List<LatLng> _carsFrom = _nearbyCarPositions(nazariya, 0);
  List<LatLng> _carsTo = _nearbyCarPositions(nazariya, 0);
  LatLng _center = nazariya;
  LatLng? _pickup;
  LatLng? _dropoff;
  LatLng? _stopPoint;
  String? _stopArea;
  List<LatLng> _route = [];
  BookingStep _step = BookingStep.pickup;
  RideClass _selectedRide = rideClasses.first;
  double _distanceKm = 3;
  int _durationMin = 10;
  String? _coupon;
  DateTime? _scheduledAt;
  bool _routing = false;
  bool _mapReady = false;
  bool _choosingStop = false;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _restoreFavorites();
    _carsTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      _carsFrom = _carsTo;
      _carsTo = _nearbyCarPositions(_center, ++_carsPhase);
      _carsMotion.forward(from: 0);
    });
  }

  Future<void> _restoreFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('wassil_favorites');
    if (saved == null) return;
    try {
      final rows = jsonDecode(saved) as List<dynamic>;
      final places = rows.map((row) {
        final item = Map<String, dynamic>.from(row as Map);
        return FavoritePlace(
          item['name'] as String,
          LatLng(
            (item['latitude'] as num).toDouble(),
            (item['longitude'] as num).toDouble(),
          ),
        );
      });
      if (mounted) setState(() => _favorites.addAll(places));
    } on FormatException {
      // Ignore corrupt optional favorites and keep the built-in locations.
    } on TypeError {
      // Ignore corrupt optional favorites and keep the built-in locations.
    }
  }

  int get _fare {
    final base = _selectedRide.fare(_distanceKm);
    final discounted = switch (_coupon) {
      'WASSIL30' => (base * .7).round(),
      'WASSIL1000' => (base - 1000).clamp(0, base).toInt(),
      _ => base,
    };
    return discounted + (_stopPoint == null ? 0 : 1000);
  }

  @override
  void dispose() {
    _carsTimer?.cancel();
    _carsMotion.dispose();
    _pulse.dispose();
    _couponController.dispose();
    super.dispose();
  }

  void _moveTo(FavoritePlace place) {
    setState(() {
      _center = place.point;
    });
    if (_mapReady) _mapController.move(place.point, 15);
  }

  Future<void> _saveFavorite() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حفظ مكان مفضل'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثال: بيت الأهل'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    setState(() => _favorites.add(FavoritePlace(name, _center)));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'wassil_favorites',
      jsonEncode(_favorites
          .map((place) => {
                'name': place.name,
                'latitude': place.point.latitude,
                'longitude': place.point.longitude,
              })
          .toList()),
    );
  }

  void _confirmPickup() {
    setState(() {
      _pickup = _center;
      _step = BookingStep.dropoff;
    });
  }

  Future<void> _confirmDropoff() async {
    if (_pickup == null) return;
    setState(() {
      _dropoff = _center;
      _step = BookingStep.ready;
    });
    await _calculateRoute();
  }

  Future<void> _calculateRoute() async {
    final waypoints = <LatLng>[
      _pickup ?? nazariya,
      if (_stopPoint != null) _stopPoint!,
      _dropoff ?? _center,
    ];
    setState(() => _routing = true);
    try {
      final encodedWaypoints = waypoints
          .map((point) => '${point.longitude},${point.latitude}')
          .join(';');
      final url = Uri.parse('https://router.project-osrm.org/route/v1/driving/'
          '$encodedWaypoints?overview=full&geometries=geojson');
      final response = await http.get(url).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw const FormatException();
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = body['routes'] as List<dynamic>;
      if (routes.isEmpty) throw const FormatException();
      final route = Map<String, dynamic>.from(routes.first as Map);
      final routeCoordinates =
          (route['geometry']['coordinates'] as List<dynamic>).cast<List<dynamic>>();
      if (!mounted) return;
      setState(() {
        _route = routeCoordinates
            .map((point) => LatLng(
                  (point[1] as num).toDouble(),
                  (point[0] as num).toDouble(),
                ))
            .toList();
        _distanceKm =
            ((route['distance'] as num).toDouble() / 1000).clamp(.5, 200).toDouble();
        _durationMin =
            ((route['duration'] as num).toDouble() / 60)
                .ceil()
                .clamp(1, 240)
                .toInt();
        _routing = false;
      });
    } catch (_) {
      if (!mounted) return;
      var approximateDistance = 0.0;
      for (var index = 0; index < waypoints.length - 1; index++) {
        approximateDistance += const Distance().as(
          LengthUnit.Kilometer,
          waypoints[index],
          waypoints[index + 1],
        );
      }
      setState(() {
        _route = waypoints;
        _distanceKm = approximateDistance.clamp(.5, 200).toDouble();
        _durationMin = (_distanceKm * 3).ceil().clamp(1, 240).toInt();
        _routing = false;
      });
      _toast('تعذّر تحميل المسار المباشر، عُرض تقدير تقريبي');
    }
  }

  Future<void> _chooseStop() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(14),
        child: GlassPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('اختر نقطة التوقف',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              for (var index = 0; index < _favorites.length; index++)
                ListTile(
                  leading: const Icon(Icons.place, color: WassilPalette.teal),
                  title: Text(_favorites[index].name),
                  onTap: () => Navigator.pop(context, index),
                ),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, -1),
                icon: const Icon(Icons.map_outlined),
                label: const Text('اختيار نقطة من الخريطة'),
              ),
              if (_stopPoint != null)
                TextButton(
                  onPressed: () => Navigator.pop(context, -2),
                  child: const Text('إزالة نقطة التوقف'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    if (selected == -1) {
      setState(() => _choosingStop = true);
      return;
    }
    if (selected == -2) {
      setState(() {
        _stopPoint = null;
        _stopArea = null;
      });
    } else {
      final favorite = _favorites[selected];
      setState(() {
        _stopPoint = favorite.point;
        _stopArea = favorite.name;
      });
    }
    await _calculateRoute();
  }

  Future<void> _confirmStop() async {
    setState(() {
      _stopPoint = _center;
      _stopArea = _labelFor(_center);
      _choosingStop = false;
    });
    await _calculateRoute();
  }

  Future<void> _chooseSchedule() async {
    final quickChoice = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(14),
        child: GlassPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('موعد الرحلة',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              ListTile(
                leading: const Icon(Icons.wb_sunny_outlined, color: WassilPalette.teal),
                title: const Text('غداً الساعة 7:30 صباحاً'),
                onTap: () => Navigator.pop(context, 0),
              ),
              ListTile(
                leading: const Icon(Icons.edit_calendar_outlined, color: WassilPalette.teal),
                title: const Text('اختيار موعد مخصص'),
                onTap: () => Navigator.pop(context, 1),
              ),
              if (_scheduledAt != null)
                TextButton(
                  onPressed: () => Navigator.pop(context, 2),
                  child: const Text('إلغاء الموعد المحدد'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || quickChoice == null) return;
    if (quickChoice == 2) {
      setState(() => _scheduledAt = null);
      return;
    }
    DateTime scheduled;
    if (quickChoice == 0) {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      scheduled = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 7, 30);
    } else {
      final now = DateTime.now();
      final date = await showDatePicker(
        context: context,
        initialDate: now.add(const Duration(days: 1)),
        firstDate: now,
        lastDate: now.add(const Duration(days: 180)),
      );
      if (date == null || !mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 7, minute: 30),
      );
      if (time == null || !mounted) return;
      scheduled = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    }
    if (!scheduled.isAfter(DateTime.now())) {
      _toast('اختر موعداً في المستقبل');
      return;
    }
    setState(() => _scheduledAt = scheduled);
  }

  void _applyCoupon() {
    final input = _couponController.text.trim().toUpperCase();
    if (input == 'WASSIL30' || input == 'WASSIL1000') {
      setState(() => _coupon = input);
      _toast('تم تفعيل كود الخصم $input');
    } else {
      setState(() => _coupon = null);
      _toast('كود الخصم غير صالح');
    }
  }

  void _book() {
    widget.onBook({
      'pickup_area': _labelFor(_pickup ?? nazariya),
      'dropoff_area': _labelFor(_dropoff ?? _center),
      'fare_iqd': _fare,
      'service_name': _selectedRide.name,
      'distance_km': _distanceKm,
      'duration_min': _durationMin,
      'stop_area': _stopArea,
      'preferences': _selectedPreferences.toList(),
      'scheduled_at': _scheduledAt?.toUtc().toIso8601String(),
      'status': _scheduledAt == null ? 'searching' : 'scheduled',
    });
  }

  String _labelFor(LatLng point) {
    FavoritePlace? nearest;
    var closest = double.infinity;
    for (final favorite in _favorites) {
      final distance = const Distance().as(LengthUnit.Meter, point, favorite.point);
      if (distance < closest) {
        nearest = favorite;
        closest = distance;
      }
    }
    return closest < 500 ? nearest!.name : 'موقع محدد على الخريطة';
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<Marker> get _markers => [
        if (_pickup != null)
          Marker(
            point: _pickup!,
            width: 38,
            height: 44,
            child: const Icon(Icons.location_on, color: WassilPalette.blue, size: 38),
          ),
        if (_dropoff != null && _step == BookingStep.ready)
          Marker(
            point: _dropoff!,
            width: 38,
            height: 44,
            child: const Icon(Icons.location_on, color: WassilPalette.orange, size: 38),
          ),
        if (_stopPoint != null)
          Marker(
            point: _stopPoint!,
            width: 38,
            height: 44,
            child: const Icon(Icons.add_location_alt,
                color: WassilPalette.teal, size: 36),
          ),
      ];

  List<Marker> _nearbyCarMarkers() {
    final progress = Curves.easeInOut.transform(_carsMotion.value);
    return List<Marker>.generate(5, (index) {
      final start = _carsFrom[index];
      final end = _carsTo[index];
      final point = LatLng(
        start.latitude + (end.latitude - start.latitude) * progress,
        start.longitude + (end.longitude - start.longitude) * progress,
      );
      return Marker(
        point: point,
        width: 38,
        height: 38,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.92),
            shape: BoxShape.circle,
            border: Border.all(color: WassilPalette.teal.withOpacity(.5)),
            boxShadow: [
              BoxShadow(
                color: WassilPalette.navy.withOpacity(.16),
                blurRadius: 8,
              ),
            ],
          ),
          child: const Icon(Icons.local_taxi,
              size: 20, color: WassilPalette.navy),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final pinColor = _choosingStop
        ? WassilPalette.teal
        : _step == BookingStep.pickup
            ? WassilPalette.blue
            : WassilPalette.orange;
    final nazariyaHour = DateTime.now().toUtc().add(const Duration(hours: 3)).hour;
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: nazariya,
              initialZoom: 14,
              onMapReady: () => _mapReady = true,
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture && mounted) {
                  setState(() => _center = camera.center);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.wassil_app',
              ),
              if (_route.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(points: _route, strokeWidth: 5, color: WassilPalette.teal),
                  ],
                ),
              MarkerLayer(markers: _markers),
                AnimatedBuilder(
                  animation: _carsMotion,
                  builder: (_, __) => MarkerLayer(markers: _nearbyCarMarkers()),
                ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          left: 12,
          right: 12,
          child: Column(
            children: [
              GlassPanel(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(
                  children: [
                    const WassilLogo(),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('وصِل | WASSIL',
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                          Text('الناصرية، ذي قار',
                              style: TextStyle(fontSize: 11, color: Colors.black54)),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'موقعي',
                      onPressed: () {
                        _mapController.move(nazariya, 14);
                        setState(() => _center = nazariya);
                      },
                      icon: const Icon(Icons.my_location, color: WassilPalette.teal),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              GlassPanel(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                radius: 16,
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome,
                        color: WassilPalette.teal, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        nazariyaHour >= 5 && nazariyaHour < 12
                            ? 'صباح الدوام! خصم WASSIL30 فعال للطلاب والموظفين'
                            : 'مشاوير المساء آمنة ومكيّفة مع وصِل',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _favorites.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (context, index) {
                    if (index == _favorites.length) {
                      return GlassPanel(
                        padding: EdgeInsets.zero,
                        radius: 18,
                        child: IconButton(
                          onPressed: _saveFavorite,
                          icon: const Icon(Icons.add, color: WassilPalette.teal),
                        ),
                      );
                    }
                    final place = _favorites[index];
                    return GlassPanel(
                      padding: EdgeInsets.zero,
                      radius: 18,
                      child: TextButton.icon(
                        onPressed: () => _moveTo(place),
                        icon: const Icon(Icons.place_outlined, size: 16),
                        label: Text(place.name, style: const TextStyle(fontSize: 12)),
                        style: TextButton.styleFrom(
                          foregroundColor: WassilPalette.navy,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        if (_step != BookingStep.ready || _choosingStop)
          Center(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) => Transform.translate(
                offset: const Offset(0, -19),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 46 + 18 * _pulse.value,
                      height: 46 + 18 * _pulse.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pinColor.withOpacity(.13 * (1 - _pulse.value)),
                      ),
                    ),
                    Icon(Icons.location_on, color: pinColor, size: 46),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          bottom: 8,
          left: 12,
          right: 12,
          child: _bottomPanel(),
        ),
        const Positioned(
          bottom: 2,
          left: 8,
          child: Text('© OpenStreetMap contributors',
              style: TextStyle(fontSize: 9, color: Colors.black54)),
        ),
      ],
    );
  }

  Widget _bottomPanel() {
    if (_choosingStop) {
      return GlassPanel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('حرّك الخريطة لاختيار نقطة التوقف',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _confirmStop,
              style: FilledButton.styleFrom(backgroundColor: WassilPalette.teal),
              child: const Text('تأكيد نقطة التوقف'),
            ),
            TextButton(
              onPressed: () => setState(() => _choosingStop = false),
              child: const Text('إلغاء'),
            ),
          ],
        ),
      );
    }
    if (_step == BookingStep.pickup || _step == BookingStep.dropoff) {
      final pickupStep = _step == BookingStep.pickup;
      return GlassPanel(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
        radius: 24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(pickupStep ? Icons.trip_origin : Icons.flag,
                    color: pickupStep ? WassilPalette.blue : WassilPalette.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pickupStep ? 'حرّك الخريطة لتحديد الانطلاق' : 'حدد وجهتك على الخريطة',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              pickupStep ? 'نقطة الانطلاق: ${_labelFor(_center)}' : 'من ${_labelFor(_pickup!)} إلى ${_labelFor(_center)}',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: pickupStep ? WassilPalette.blue : WassilPalette.orange,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: pickupStep ? _confirmPickup : _confirmDropoff,
              child: Text(
                pickupStep ? 'تأكيد نقطة الانطلاق' : 'تأكيد الوجهة ورسم المسار',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      radius: 24,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 340),
        child: ListView(
          shrinkWrap: true,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('اختر فئة سيارتك',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                ),
                if (_routing)
                  const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Text('${_distanceKm.toStringAsFixed(1)} كم • $_durationMin د',
                      style: const TextStyle(color: Colors.black54, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 7),
            for (final ride in rideClasses) _rideTile(ride),
            const SizedBox(height: 3),
            OutlinedButton.icon(
              onPressed: _chooseStop,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(_stopPoint == null
                  ? '+ إضافة توقف إضافي بالطريق'
                  : 'تعديل التوقف: ${_stopArea ?? 'نقطة محددة'}'),
            ),
            if (_stopPoint != null)
              Align(
                alignment: Alignment.centerRight,
                child: Text('توقف إضافي +1,000 د.ع',
                    style: TextStyle(
                        fontSize: 11, color: WassilPalette.teal)),
              ),
            const SizedBox(height: 5),
            const Text('تفضيلات الرحلة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            Wrap(
              spacing: 5,
              runSpacing: -8,
              children: [
                _preferenceChip('تبريد شغّال ❄️'),
                _preferenceChip('مساحة لجنط وأغراض 🧳'),
                _preferenceChip('رحلة هادئة 🔇'),
                _preferenceChip('مسار سريع (تجنب الازدحام) ⚡'),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'كود الخصم',
                      isDense: true,
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: _applyCoupon, child: const Text('تفعيل')),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_selectedRide.name} • ${_distanceKm.toStringAsFixed(1)} كم',
                        style: const TextStyle(fontSize: 12)),
                    TextButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => SplitFareDialog(fare: _fare),
                      ),
                      icon: const Icon(Icons.group_outlined, size: 15),
                      label: const Text('تقسيم الأجرة'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 27),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (_coupon != null)
                      Text(
                        '${_selectedRide.fare(_distanceKm) + (_stopPoint == null ? 0 : 1000)}',
                        style: const TextStyle(
                          color: Colors.black45,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    const SizedBox(width: 5),
                    Text('$_fare د.ع',
                        style: const TextStyle(
                            fontSize: 17,
                            color: WassilPalette.teal,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: WassilPalette.navy,
                      foregroundColor: WassilPalette.lime,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: _routing ? null : _book,
                    child: Text(
                      _scheduledAt == null ? 'اطلب رحلة' : 'حجز مجدول',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: 'جدولة الرحلة',
                  onPressed: _chooseSchedule,
                  icon: const Icon(Icons.calendar_month),
                ),
              ],
            ),
            if (_scheduledAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  'موعد الرحلة: ${_scheduledAt!.day}/${_scheduledAt!.month} • ${_scheduledAt!.hour.toString().padLeft(2, '0')}:${_scheduledAt!.minute.toString().padLeft(2, '0')}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: WassilPalette.teal, fontSize: 11),
                ),
              ),
            TextButton(
              onPressed: () => setState(() {
                _step = BookingStep.pickup;
                _route = [];
                _pickup = null;
                _dropoff = null;
              }),
              child: const Text('تعديل نقاط الرحلة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preferenceChip(String label) {
    final selected = _selectedPreferences.contains(label);
    return FilterChip(
      selected: selected,
      label: Text(label, style: const TextStyle(fontSize: 10)),
      selectedColor: WassilPalette.lime,
      checkmarkColor: WassilPalette.navy,
      backgroundColor: Colors.white.withOpacity(.8),
      side: BorderSide(color: WassilPalette.navy.withOpacity(.12)),
      onSelected: (value) => setState(() {
        if (value) {
          _selectedPreferences.add(label);
        } else {
          _selectedPreferences.remove(label);
        }
      }),
    );
  }

  Widget _rideTile(RideClass ride) {
    final selected = _selectedRide.name == ride.name;
    final basePrice = ride.fare(_distanceKm);
    final stopFee = _stopPoint == null ? 0 : 1000;
    final price = basePrice + stopFee;
    final discount = ride.name == _selectedRide.name ? _coupon : null;
    final shown = switch (discount) {
      'WASSIL30' => (basePrice * .7).round() + stopFee,
      'WASSIL1000' =>
        (basePrice - 1000).clamp(0, basePrice).toInt() + stopFee,
      _ => price,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: GlassPanel(
        radius: 15,
        padding: EdgeInsets.zero,
        color: selected ? WassilPalette.navy : Colors.white,
        child: ListTile(
          dense: true,
          onTap: () => setState(() => _selectedRide = ride),
          leading: Icon(ride.icon,
              color: selected ? WassilPalette.lime : WassilPalette.teal),
          title: Text(ride.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : WassilPalette.navy,
              )),
          subtitle: Text(ride.subtitle,
              style: TextStyle(
                fontSize: 10,
                color: selected ? Colors.white70 : Colors.black54,
              )),
          trailing: Text('$shown د.ع',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: selected ? WassilPalette.lime : WassilPalette.navy,
              )),
        ),
      ),
    );
  }
}

class TripProgressScreen extends StatefulWidget {
  const TripProgressScreen({
    super.key,
    required this.trip,
    required this.onCancel,
    required this.onFinish,
  });
  final Map<String, dynamic> trip;
  final VoidCallback onCancel;
  final VoidCallback onFinish;

  @override
  State<TripProgressScreen> createState() => _TripProgressScreenState();
}

class _TripProgressScreenState extends State<TripProgressScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _radar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();
  Timer? _fallback;
  Stream<List<Map<String, dynamic>>>? _tripStream;
  bool _simulatedAccepted = false;
  bool _accepted = false;

  @override
  void initState() {
    super.initState();
    final id = widget.trip['id'];
    if (id != null && isSupabaseConfigured) {
      _tripStream = Supabase.instance.client
          .from('trips')
          .stream(primaryKey: ['id'])
          .eq('id', id);
    }
    _fallback = Timer(const Duration(seconds: 6), () {
      if (mounted && !_accepted) {
        setState(() {
          _simulatedAccepted = true;
          _accepted = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _fallback?.cancel();
    _radar.dispose();
    super.dispose();
  }

  void _handleRows(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty || rows.first['status'] != 'accepted' || _accepted) return;
    _fallback?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _accepted = true);
    });
  }

  Future<void> _shareTrip() async {
    final text = 'رحلتي مع وصِل\n'
        'الكابتن: محمد جاسم\nالسيارة: تويوتا كورولا بيضاء • ذي قار 5832\n'
        'المسار: ${widget.trip['pickup_area']} إلى ${widget.trip['dropoff_area']}\n'
        'الأجرة: ${widget.trip['fare_iqd']} د.ع';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('نُسخت تفاصيل الرحلة، أرسلها لعائلتك')),
      );
    }
  }

  Future<void> _callDriver() async {
    final uri = Uri(scheme: 'tel', path: '07800000000');
    try {
      if (await canLaunchUrl(uri)) await launchUrl(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذّر بدء الاتصال')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _tripStream,
      builder: (context, snapshot) {
        final rows = snapshot.data;
        if (rows != null) _handleRows(rows);
        final accepted = _accepted ||
            (rows?.isNotEmpty == true && rows!.first['status'] == 'accepted');
        return Scaffold(
          backgroundColor: WassilPalette.bg,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: const Text('رحلتك مع وصِل',
                style: TextStyle(fontWeight: FontWeight.w900)),
            actions: const [Padding(padding: EdgeInsets.all(12), child: WassilLogo())],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!accepted) _searchingCard() else _driverCard(),
              const SizedBox(height: 14),
              _tripDetails(),
              const SizedBox(height: 14),
              if (accepted)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _callDriver,
                        icon: const Icon(Icons.call),
                        label: const Text('اتصال بالكابتن'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _shareTrip,
                        icon: const Icon(Icons.ios_share),
                        label: const Text('مشاركة للأمان'),
                      ),
                    ),
                  ],
                )
              else
                OutlinedButton.icon(
                  onPressed: widget.onCancel,
                  icon: const Icon(Icons.close),
                  label: const Text('إلغاء الطلب'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                ),
              if (accepted) ...[
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: widget.onFinish,
                  style: FilledButton.styleFrom(
                    backgroundColor: WassilPalette.teal,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('إنهاء الرحلة وتقييم الكابتن'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _searchingCard() => GlassPanel(
        padding: const EdgeInsets.all(22),
        color: WassilPalette.navy,
        child: Column(
          children: [
            SizedBox(
              height: 140,
              width: 140,
              child: AnimatedBuilder(
                animation: _radar,
                builder: (_, __) => CustomPaint(
                  painter: RadarPainter(_radar.value),
                  child: const Center(
                    child: Icon(Icons.local_taxi, size: 35, color: WassilPalette.lime),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text('نبحث عن أقرب كابتن إليك',
                style: TextStyle(
                    color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text(
              _simulatedAccepted
                  ? 'تم تأكيد كابتن تجريبي لمتابعة الرحلة'
                  : 'سيصلك تأكيد فور قبول الكابتن للطلب',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );

  Widget _driverCard() => GlassPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 27,
                backgroundColor: WassilPalette.navy,
                child: Icon(Icons.person, color: WassilPalette.lime),
              ),
              title: Text('محمد جاسم',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
              subtitle: Text('تويوتا كورولا • أبيض\nذي قار 5832'),
              trailing: Text('★ 4.9',
                  style: TextStyle(color: WassilPalette.orange, fontWeight: FontWeight.bold)),
            ),
            if (_simulatedAccepted)
              const Text('وضع تجريبي: تم تعيين كابتن افتراضي',
                  style: TextStyle(fontSize: 11, color: Colors.black54)),
          ],
        ),
      );

  Widget _tripDetails() => GlassPanel(
        child: Column(
          children: [
            _routeLine(Icons.trip_origin, WassilPalette.blue,
                'الانطلاق', '${widget.trip['pickup_area']}'),
            const Divider(height: 20),
            if (widget.trip['stop_area'] != null) ...[
              const Divider(height: 20),
              _routeLine(Icons.add_location_alt, WassilPalette.teal,
                  'التوقف', '${widget.trip['stop_area']}'),
            ],
            const Divider(height: 20),
            _routeLine(Icons.flag, WassilPalette.orange,
                'الوجهة', '${widget.trip['dropoff_area']}'),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${widget.trip['service_name']}'),
                Text('${widget.trip['fare_iqd']} د.ع',
                    style: const TextStyle(
                        color: WassilPalette.teal,
                        fontSize: 18,
                        fontWeight: FontWeight.w900)),
              ],
            ),
            const SizedBox(height: 5),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${widget.trip['distance_km'] ?? '—'} كم • ${widget.trip['duration_min'] ?? '—'} دقيقة تقريباً',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
            if (widget.trip['preferences'] is List &&
                (widget.trip['preferences'] as List).isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 5,
                  children: (widget.trip['preferences'] as List)
                      .map((item) => Chip(
                            label: Text('$item',
                                style: const TextStyle(fontSize: 10)),
                            visualDensity: VisualDensity.compact,
                          ))
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      );

  Widget _routeLine(IconData icon, Color color, String label, String value) => Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(color: Colors.black54)),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      );
}

class RadarPainter extends CustomPainter {
  const RadarPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;
    for (var i = 0; i < 3; i++) {
      final radius = maxRadius * ((progress + i / 3) % 1);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = WassilPalette.teal.withOpacity((1 - radius / maxRadius) * .45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawCircle(center, 29, Paint()..color = WassilPalette.navy);
  }

  @override
  bool shouldRepaint(covariant RadarPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class TripsPage extends StatelessWidget {
  const TripsPage({
    super.key,
    required this.trips,
    required this.loading,
    required this.onRefresh,
    required this.onReportLost,
  });
  final List<Map<String, dynamic>> trips;
  final bool loading;
  final Future<void> Function() onRefresh;
  final Future<void> Function(Map<String, dynamic>, String) onReportLost;

  @override
  Widget build(BuildContext context) {
    final scheduled =
        trips.where((trip) => trip['status'] == 'scheduled').toList();
    final previous =
        trips.where((trip) => trip['status'] != 'scheduled').toList();
    return Scaffold(
      backgroundColor: WassilPalette.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('رحلاتي', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: loading && trips.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : trips.isEmpty
              ? const Center(child: Text('لا توجد رحلات بعد، ابدأ مشوارك الأول'))
              : RefreshIndicator(
                  onRefresh: onRefresh,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (scheduled.isNotEmpty) ...[
                        const _TripSectionTitle(
                            icon: Icons.event_available, title: 'رحلات مجدولة'),
                        for (final trip in scheduled) _tripCard(context, trip),
                        const SizedBox(height: 16),
                      ],
                      if (previous.isNotEmpty) ...[
                        const _TripSectionTitle(
                            icon: Icons.history, title: 'الرحلات السابقة'),
                        for (final trip in previous) _tripCard(context, trip),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _tripCard(BuildContext context, Map<String, dynamic> trip) {
    final isScheduled = trip['status'] == 'scheduled';
    final schedule = DateTime.tryParse('${trip['scheduled_at'] ?? ''}')?.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          leading: const CircleAvatar(
            backgroundColor: WassilPalette.navy,
            child: Icon(Icons.local_taxi, color: WassilPalette.lime),
          ),
          title: Text(
            '${trip['pickup_area'] ?? '—'} ← ${trip['dropoff_area'] ?? '—'}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            '${trip['service_name'] ?? 'وصِل'} • ${_statusLabel('${trip['status'] ?? ''}')}'
            '${isScheduled && schedule != null ? '\n${_formatDate(schedule.toIso8601String())} • ${schedule.hour.toString().padLeft(2, '0')}:${schedule.minute.toString().padLeft(2, '0')}' : '\n${_formatDate(trip['created_at'])}'}',
          ),
          trailing: Text('${trip['fare_iqd'] ?? '—'} د.ع',
              style: const TextStyle(
                  color: WassilPalette.teal, fontWeight: FontWeight.w900)),
          children: [
            if (trip['stop_area'] != null)
              ListTile(
                dense: true,
                leading: const Icon(Icons.add_location_alt, color: WassilPalette.teal),
                title: Text('توقف إضافي: ${trip['stop_area']}'),
              ),
            if (trip['preferences'] is List &&
                (trip['preferences'] as List).isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Wrap(
                  spacing: 4,
                  children: (trip['preferences'] as List)
                      .map((item) => Chip(
                            label: Text('$item',
                                style: const TextStyle(fontSize: 10)),
                            visualDensity: VisualDensity.compact,
                          ))
                      .toList(),
                ),
              ),
            if (trip['status'] == 'completed')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _openLostReport(context, trip),
                  icon: const Icon(Icons.backpack_outlined),
                  label: const Text('نسيت غرضاً في السيارة 🎒'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLostReport(
    BuildContext context,
    Map<String, dynamic> trip,
  ) async {
    final controller = TextEditingController();
    final description = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('بلاغ عن غرض مفقود'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'صف الغرض ومكان تركه',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('إرسال البلاغ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (description == null || description.isEmpty || !context.mounted) return;
    await onReportLost(trip, description);
  }

  static String _statusLabel(String status) => switch (status) {
        'completed' => 'مكتملة',
        'cancelled' => 'ملغاة',
        'accepted' => 'مقبولة',
        'searching' => 'قيد البحث',
        'scheduled' => 'مجدولة',
        _ => 'رحلة',
      };

  static String _formatDate(dynamic value) {
    if (value == null) return '';
    final date = DateTime.tryParse(value.toString());
    if (date == null) return '';
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _TripSectionTitle extends StatelessWidget {
  const _TripSectionTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Row(
          children: [
            Icon(icon, color: WassilPalette.teal),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w900)),
          ],
        ),
      );
}

class SplitFareDialog extends StatefulWidget {
  const SplitFareDialog({super.key, required this.fare});
  final int fare;

  @override
  State<SplitFareDialog> createState() => _SplitFareDialogState();
}

class _SplitFareDialogState extends State<SplitFareDialog> {
  int _passengers = 2;

  int get _share => ((widget.fare / _passengers / 250).round() * 250);

  Future<void> _copySplit() async {
    final message = 'أجرة رحلتنا مع وصِل ${widget.fare} د.ع، '
        'مقسمة على $_passengers أشخاص: $_share د.ع للشخص.';
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ رسالة تقسيم الأجرة')),
    );
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassPanel(
          radius: 25,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.groups_rounded,
                  size: 38, color: WassilPalette.teal),
              const SizedBox(height: 8),
              const Text('تقسيم الأجرة',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('الأجرة الكلية ${widget.fare} د.ع'),
              const SizedBox(height: 13),
              Wrap(
                spacing: 8,
                children: [2, 3, 4]
                    .map((count) => ChoiceChip(
                          label: Text('$count ركاب'),
                          selected: _passengers == count,
                          selectedColor: WassilPalette.lime,
                          onSelected: (_) =>
                              setState(() => _passengers = count),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 13),
              Text(
                '$_share د.ع للشخص',
                style: const TextStyle(
                    color: WassilPalette.teal,
                    fontSize: 24,
                    fontWeight: FontWeight.w900),
              ),
              const Text('تم التقريب لأقرب 250 دينار'),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _copySplit,
                  icon: const Icon(Icons.copy),
                  label: const Text('نسخ رسالة التقسيم'),
                ),
              ),
            ],
          ),
        ),
      );
}

class DigitalReceiptDialog extends StatelessWidget {
  const DigitalReceiptDialog({super.key, required this.trip});
  final Map<String, dynamic> trip;

  String get _reference {
    final id = trip['id']?.toString();
    if (id == null || id.isEmpty) {
      return 'W-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    }
    return 'W-${id.length > 8 ? id.substring(id.length - 8) : id}';
  }

  String get _receiptText {
    final date = DateTime.tryParse(
          '${trip['completed_at'] ?? trip['created_at'] ?? ''}',
        )?.toLocal() ??
        DateTime.now();
    return 'وصل رحلة وصِل\nرقم الرحلة: $_reference\n'
        'التاريخ: ${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}\n'
        'من: ${trip['pickup_area']}\nإلى: ${trip['dropoff_area']}\n'
        'الكابتن: ${trip['driver_name'] ?? 'محمد جاسم'}\n'
        'السيارة: ${trip['driver_plate'] ?? 'ذي قار 5832'}\n'
        'الأجرة المدفوعة: ${trip['fare_iqd']} د.ع';
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _receiptText));
    if (!context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ وصل الرحلة')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(
          '${trip['completed_at'] ?? trip['created_at'] ?? ''}',
        )?.toLocal() ??
        DateTime.now();
    return Dialog(
      backgroundColor: Colors.transparent,
      child: GlassPanel(
        radius: 26,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: WassilLogo(size: 48)),
            const SizedBox(height: 8),
            const Center(
              child: Text('وصل رحلة وصِل',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            Center(
              child: Text('رقم الرحلة $_reference',
                  style: const TextStyle(color: Colors.black54)),
            ),
            const Divider(height: 24),
            _receiptLine('التاريخ',
                '${date.day}/${date.month}/${date.year} • ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'),
            _receiptLine('الانطلاق', '${trip['pickup_area']}'),
            _receiptLine('الوصول', '${trip['dropoff_area']}'),
            _receiptLine('الكابتن', '${trip['driver_name'] ?? 'محمد جاسم'}'),
            _receiptLine('رقم السيارة', '${trip['driver_plate'] ?? 'ذي قار 5832'}'),
            const Divider(height: 22),
            Text(
              '${trip['fare_iqd']} د.ع',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: WassilPalette.teal,
                  fontSize: 24,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _copy(context),
              icon: const Icon(Icons.copy),
              label: const Text('نسخ الوصل'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _receiptLine(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 90,
              child: Text(label, style: const TextStyle(color: Colors.black54)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}

class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  Future<void> _copy(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تم نسخ الكود $code')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WassilPalette.bg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('العروض والمحفظة',
              style: TextStyle(fontWeight: FontWeight.w900)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassPanel(
              color: WassilPalette.navy,
              padding: const EdgeInsets.all(22),
              child: const Row(
                children: [
                  Icon(Icons.stars_rounded, color: WassilPalette.lime, size: 42),
                  SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('نقاط وصِل', style: TextStyle(color: Colors.white70)),
                      Text('120 نقطة',
                          style: TextStyle(
                              color: WassilPalette.lime,
                              fontSize: 23,
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 17),
            const Text('كوبوناتك الجاهزة',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            _couponCard(
              context,
              'WASSIL30',
              'خصم 30% على أجرة الرحلة',
              Icons.percent,
            ),
            const SizedBox(height: 10),
            _couponCard(
              context,
              'WASSIL1000',
              'خصم 1,000 دينار عراقي',
              Icons.payments_outlined,
            ),
          ],
        ),
      );

  Widget _couponCard(
    BuildContext context,
    String code,
    String description,
    IconData icon,
  ) =>
      GlassPanel(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: WassilPalette.lime.withOpacity(.4),
            child: Icon(icon, color: WassilPalette.navy),
          ),
          title: Text(code, style: const TextStyle(fontWeight: FontWeight.w900)),
          subtitle: Text(description),
          trailing: IconButton(
            onPressed: () => _copy(context, code),
            icon: const Icon(Icons.copy, color: WassilPalette.teal),
            tooltip: 'نسخ الكود',
          ),
        ),
      );
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.name,
    required this.phone,
    required this.onSave,
  });
  final String name;
  final String phone;
  final Future<void> Function(String name, String phone) onSave;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController _name =
      TextEditingController(text: widget.name);
  late final TextEditingController _phone =
      TextEditingController(text: widget.phone);
  bool _saving = false;

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.name != widget.name && _name.text != widget.name) {
      _name.text = widget.name;
    }
    if (oldWidget.phone != widget.phone && _phone.text != widget.phone) {
      _phone.text = widget.phone;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WassilPalette.bg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('حسابي', style: TextStyle(fontWeight: FontWeight.w900)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassPanel(
              color: WassilPalette.navy,
              padding: const EdgeInsets.all(22),
              child: const Row(
                children: [
                  WassilLogo(size: 58),
                  SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('أهلاً بك في وصِل',
                          style: TextStyle(color: Colors.white70)),
                      Text('رحلتك تبدأ هنا',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('بياناتك الشخصية',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      prefixIcon: Icon(Icons.phone_android),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            await widget.onSave(_name.text, _phone.text);
                            if (mounted) setState(() => _saving = false);
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: WassilPalette.navy,
                      foregroundColor: WassilPalette.lime,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('حفظ البيانات',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class RatingDialog extends StatefulWidget {
  const RatingDialog({super.key, required this.onSubmit});
  final void Function(int rating, String note) onSubmit;

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  int _rating = 5;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassPanel(
          padding: const EdgeInsets.all(22),
          radius: 26,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.celebration, color: WassilPalette.teal, size: 40),
              const SizedBox(height: 8),
              const Text('وصلت بالسلامة!',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const Text('قيّم تجربتك مع الكابتن'),
              const SizedBox(height: 13),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) => IconButton(
                    onPressed: () => setState(() => _rating = index + 1),
                    icon: Icon(
                      index < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: WassilPalette.orange,
                      size: 32,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: _note,
                decoration: const InputDecoration(
                  hintText: 'ملاحظة سريعة (اختياري)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    widget.onSubmit(_rating, _note.text.trim());
                    Navigator.pop(context);
                  },
                  child: const Text('إرسال التقييم'),
                ),
              ),
            ],
          ),
        ),
      );
}
