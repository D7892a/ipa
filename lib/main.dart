import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'https://uaaxwivqzafevvqowdrx.supabase.co';
const String supabaseAnonKey = 'sb_publishable_PJ9gxCPkXIfbpkYphPh-Wg_MYGyL59Z';

bool _supabaseReady = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    _supabaseReady = true;
  } catch (_) {
    _supabaseReady = false;
  }
  runApp(const WassilApp());
}

class WassilPalette {
  static const navy = Color(0xFF22313F);
  static const lime = Color(0xFFD9E838);
  static const teal = Color(0xFF1DB5B0);
  static const background = Color(0xFFF4F5F0);
}

const LatLng _nasiriyahCenter = LatLng(31.0530, 46.2570);

class WassilApp extends StatelessWidget {
  const WassilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'وصِل | WASSIL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: WassilPalette.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: WassilPalette.navy,
          primary: WassilPalette.navy,
          secondary: WassilPalette.lime,
          tertiary: WassilPalette.teal,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: WassilPalette.navy,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: CustomerLoginScreen(),
      ),
    );
  }
}

class CustomerLoginScreen extends StatefulWidget {
  const CustomerLoginScreen({super.key});

  @override
  State<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}

class _CustomerLoginScreenState extends State<CustomerLoginScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final name = _nameController.text.trim().isEmpty
        ? 'زبون وصِل'
        : _nameController.text.trim();
    final phone = _phoneController.text.trim().isEmpty
        ? '07800000000'
        : _phoneController.text.trim();
    setState(() => _loading = true);
    var userId = 'local-${DateTime.now().millisecondsSinceEpoch}';

    if (_supabaseReady) {
      try {
        final client = Supabase.instance.client;
        final existing = await client
            .from('users')
            .select('id')
            .eq('phone', phone)
            .maybeSingle();
        if (existing != null) {
          userId = existing['id'].toString();
        } else {
          final inserted = await client.from('users').insert({
            'full_name': name,
            'phone': phone,
            'password': 'otp_verified',
            'role': 'rider',
          }).select('id').single();
          userId = inserted['id'].toString();
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تعذر الاتصال بالحساب. ستتم المتابعة كضيف.'),
            ),
          );
        }
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: CustomerHome(
            userId: userId,
            userName: name,
            userPhone: phone,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WassilPalette.navy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: WassilPalette.lime,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.local_taxi_rounded,
                    size: 48,
                    color: WassilPalette.navy,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'وصِل | WASSIL',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'رحلتك تبدأ بخطوة',
                  style: TextStyle(color: WassilPalette.lime, fontSize: 15),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'أهلاً بك في وصِل',
                        style: TextStyle(
                          color: WassilPalette.navy,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'الاسم',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف',
                          prefixIcon: Icon(Icons.phone_android),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: WassilPalette.lime,
                          foregroundColor: WassilPalette.navy,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: _loading ? null : _continue,
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'ابدأ طلب رحلتك',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CustomerHome extends StatefulWidget {
  final String userId;
  final String userName;
  final String userPhone;

  const CustomerHome({
    super.key,
    required this.userId,
    required this.userName,
    required this.userPhone,
  });

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _tabIndex = 0;
  final List<Map<String, dynamic>> _trips = [];
  final GlobalKey<_RideBookingPageState> _bookingKey =
      GlobalKey<_RideBookingPageState>();

  @override
  void initState() {
    super.initState();
    unawaited(_loadTrips());
  }

  Future<void> _loadTrips() async {
    if (!_supabaseReady) return;
    try {
      final result = await Supabase.instance.client
          .from('trips')
          .select()
          .eq('rider_id', widget.userId)
          .limit(30);
      if (!mounted) return;
      setState(() {
        _trips
          ..clear()
          ..addAll(result.map((trip) => Map<String, dynamic>.from(trip)));
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحميل سجل الرحلات حالياً.')),
        );
      }
    }
  }

  void _addTrip(Map<String, dynamic> trip) {
    setState(() => _trips.insert(0, trip));
  }

  void _updateTrip(Map<String, dynamic> trip) {
    final index = _trips.indexWhere((item) => item['id'] == trip['id']);
    if (index >= 0) setState(() => _trips[index] = trip);
  }

  void _signOut() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const Directionality(
          textDirection: TextDirection.rtl,
          child: CustomerLoginScreen(),
        ),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.local_taxi_outlined),
        selectedIcon: Icon(Icons.local_taxi),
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
        icon: Icon(Icons.account_circle_outlined),
        selectedIcon: Icon(Icons.account_circle),
        label: 'حسابي',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_on, color: WassilPalette.lime),
            SizedBox(width: 6),
            Text(
              'وصِل | WASSIL',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          RideBookingPage(
            key: _bookingKey,
            riderId: widget.userId,
            onTripCreated: _addTrip,
            onTripChanged: _updateTrip,
          ),
          TripsPage(trips: _trips),
          OffersPage(
            onUseOffer: (code) {
              _bookingKey.currentState?.applyCoupon(code);
              setState(() => _tabIndex = 0);
            },
          ),
          AccountPage(
            name: widget.userName,
            phone: widget.userPhone,
            onSignOut: _signOut,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) {
          setState(() => _tabIndex = index);
          if (index == 1) unawaited(_loadTrips());
        },
        destinations: destinations,
      ),
    );
  }
}

class FavoritePlace {
  final String name;
  final LatLng point;
  const FavoritePlace(this.name, this.point);
}

const List<FavoritePlace> _favoritePlaces = [
  FavoritePlace('البيت المنصورية', LatLng(31.0328, 46.2380)),
  FavoritePlace('كلية مزايا الجامعة', LatLng(31.0633, 46.2573)),
  FavoritePlace('شارع الحبوبي', LatLng(31.0541, 46.2586)),
  FavoritePlace('سوق الثورة', LatLng(31.0438, 46.2521)),
  FavoritePlace('صوب الشامية', LatLng(31.0608, 46.2428)),
];

class RideCategory {
  final String name;
  final String description;
  final IconData icon;
  final int startFare;
  final int farePerKm;

  const RideCategory({
    required this.name,
    required this.description,
    required this.icon,
    required this.startFare,
    required this.farePerKm,
  });

  int fareForDistance(double km) => startFare + (farePerKm * km).round();
}

const List<RideCategory> _rideCategories = [
  RideCategory(
    name: 'وصِل اقتصادي',
    description: 'مشوارك اليومي بسعر مناسب',
    icon: Icons.directions_car_outlined,
    startFare: 1500,
    farePerKm: 500,
  ),
  RideCategory(
    name: 'وصِل مريح',
    description: 'مساحة أوسع وراحة أكثر',
    icon: Icons.airline_seat_recline_extra,
    startFare: 2200,
    farePerKm: 650,
  ),
  RideCategory(
    name: 'توصيل دوام وطلاب',
    description: 'للمشاوير اليومية والالتزام بالمواعيد',
    icon: Icons.school_outlined,
    startFare: 1800,
    farePerKm: 450,
  ),
  RideCategory(
    name: 'وصِل VIP',
    description: 'تجربة مميزة وسيارة حديثة',
    icon: Icons.stars_rounded,
    startFare: 3500,
    farePerKm: 900,
  ),
];

int fareAfterDiscount(int fare, String code) {
  switch (code.trim().toUpperCase()) {
    case 'WASSIL30':
      return (fare * 0.7).round();
    case 'WASSIL1000':
      return (fare - 1000).clamp(0, fare).toInt();
    default:
      return fare;
  }
}

class RoadRoute {
  final List<LatLng> points;
  final double distanceKm;

  const RoadRoute({required this.points, required this.distanceKm});
}

Future<RoadRoute> _getRoadRoute(LatLng from, LatLng to) async {
  final coordinates =
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}';
  final uri = Uri.https(
    'router.project-osrm.org',
    '/route/v1/driving/$coordinates',
    {'overview': 'full', 'geometries': 'geojson', 'steps': 'false'},
  );
  final response = await http.get(uri).timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) throw const FormatException();
  final json = jsonDecode(response.body) as Map<String, dynamic>;
  final routes = json['routes'] as List<dynamic>;
  if (routes.isEmpty) throw const FormatException();
  final route = routes.first as Map<String, dynamic>;
  final geometry = route['geometry'] as Map<String, dynamic>;
  final coordinatesList = geometry['coordinates'] as List<dynamic>;
  final points = coordinatesList.map((coordinate) {
    final point = coordinate as List<dynamic>;
    return LatLng(
      (point[1] as num).toDouble(),
      (point[0] as num).toDouble(),
    );
  }).toList();
  return RoadRoute(
    points: points,
    distanceKm: (route['distance'] as num).toDouble() / 1000,
  );
}

class RideBookingPage extends StatefulWidget {
  final String riderId;
  final ValueChanged<Map<String, dynamic>> onTripCreated;
  final ValueChanged<Map<String, dynamic>> onTripChanged;

  const RideBookingPage({
    super.key,
    required this.riderId,
    required this.onTripCreated,
    required this.onTripChanged,
  });

  @override
  State<RideBookingPage> createState() => _RideBookingPageState();
}

class _RideBookingPageState extends State<RideBookingPage>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  final TextEditingController _couponController = TextEditingController();
  late final AnimationController _markerPulse;
  LatLng? _pickup;
  LatLng? _destination;
  String _pickupName = '';
  String _destinationName = '';
  List<LatLng> _routePoints = [];
  double _distanceKm = 0;
  int _stage = 0;
  int _selectedCategory = 0;
  bool _loadingRoute = false;
  bool _submitting = false;
  Map<String, dynamic>? _activeTrip;

  @override
  void initState() {
    super.initState();
    _markerPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.9,
      upperBound: 1.12,
    )..repeat(reverse: true);
  }

  String get _coupon => _couponController.text.trim().toUpperCase();
  bool get _hasValidCoupon =>
      _coupon == 'WASSIL30' || _coupon == 'WASSIL1000';

  @override
  void dispose() {
    _markerPulse.dispose();
    _mapController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  void applyCoupon(String code) {
    _couponController.text = code;
    setState(() {});
  }

  void _moveTo(FavoritePlace place) {
    _mapController.move(place.point, 15);
  }

  String _pointName(LatLng point) =>
      '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';

  void _confirmPickup() {
    final point = _mapController.camera.center;
    setState(() {
      _pickup = point;
      _pickupName = _pointName(point);
      _destination = null;
      _routePoints = [];
      _stage = 1;
    });
  }

  Future<void> _confirmDestination() async {
    final from = _pickup;
    if (from == null) return;
    final to = _mapController.camera.center;
    if (const Distance().as(LengthUnit.Meter, from, to) < 80) {
      _showMessage('حرّك الخريطة لمكان أبعد لاختيار وجهتك.');
      return;
    }
    setState(() {
      _loadingRoute = true;
      _destination = to;
      _destinationName = _pointName(to);
    });
    try {
      final route = await _getRoadRoute(from, to);
      if (!mounted) return;
      setState(() {
        _routePoints = route.points;
        _distanceKm = route.distanceKm;
        _stage = 2;
        _loadingRoute = false;
      });
      if (route.points.length > 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(route.points),
              padding: EdgeInsets.fromLTRB(
                56,
                76,
                56,
                MediaQuery.sizeOf(context).height * 0.4,
              ),
            ),
          );
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _destination = null;
        _destinationName = '';
        _loadingRoute = false;
      });
      _showMessage('تعذر رسم المسار الآن. تحقق من اتصالك وحاول مجدداً.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  int _priceFor(RideCategory category) {
    final undiscounted = category.fareForDistance(_distanceKm);
    return _hasValidCoupon
        ? fareAfterDiscount(undiscounted, _coupon)
        : undiscounted;
  }

  Future<void> _requestRide() async {
    if (_pickup == null || _destination == null || _submitting) return;
    if (!_supabaseReady) {
      _showMessage('يتطلب طلب الرحلة اتصالاً بالإنترنت. حاول مجدداً لاحقاً.');
      return;
    }
    final category = _rideCategories[_selectedCategory];
    final trip = <String, dynamic>{
      'rider_id': widget.riderId,
      'pickup_area': _pickupName,
      'dropoff_area': _destinationName,
      'fare_iqd': _priceFor(category),
      'status': 'searching',
      'service_type': category.name,
      'distance_km': double.parse(_distanceKm.toStringAsFixed(2)),
      'discount_code': _hasValidCoupon ? _coupon : null,
    };

    setState(() => _submitting = true);
    try {
      final savedTrip = await Supabase.instance.client
          .from('trips')
          .insert({
            'rider_id': trip['rider_id'],
            'pickup_area': trip['pickup_area'],
            'dropoff_area': trip['dropoff_area'],
            'fare_iqd': trip['fare_iqd'],
            'status': trip['status'],
          })
          .select('id')
          .single();
      trip['id'] = savedTrip['id'];
      if (!mounted) return;
      widget.onTripCreated(trip);
      setState(() {
        _activeTrip = trip;
        _stage = 3;
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage('تعذر إرسال الطلب. يرجى المحاولة مرة أخرى.');
    }
  }

  Future<void> _cancelRide() async {
    final trip = _activeTrip;
    if (trip != null && trip['id'] != null && _supabaseReady) {
      try {
        await Supabase.instance.client
            .from('trips')
            .update({'status': 'cancelled'})
            .eq('id', trip['id']);
      } catch (_) {
        _showMessage('تعذر إلغاء الطلب حالياً. حاول مرة أخرى.');
        return;
      }
    }
    if (!mounted) return;
    final cancelledTrip = {...?trip, 'status': 'cancelled'};
    if (trip != null) widget.onTripChanged(cancelledTrip);
    setState(() {
      _activeTrip = null;
      _stage = 0;
      _pickup = null;
      _destination = null;
      _routePoints = [];
      _couponController.clear();
    });
    _showMessage('تم إلغاء طلب الرحلة.');
  }

  Widget _buildMap() {
    final points = <Marker>[];
    if (_pickup != null && _stage >= 2) {
      points.add(
        Marker(
          point: _pickup!,
          width: 38,
          height: 38,
          child: const Icon(Icons.trip_origin, color: Colors.blue, size: 32),
        ),
      );
    }
    if (_destination != null && _stage >= 2) {
      points.add(
        Marker(
          point: _destination!,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on,
            color: Colors.deepOrange,
            size: 38,
          ),
        ),
      );
    }

    return FlutterMap(
      mapController: _mapController,
      options: const MapOptions(
        initialCenter: _nasiriyahCenter,
        initialZoom: 14,
        minZoom: 11,
        maxZoom: 19,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.wassil_app',
        ),
        if (_routePoints.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(
                points: _routePoints,
                color: WassilPalette.teal,
                strokeWidth: 5,
              ),
            ],
          ),
        if (points.isNotEmpty) MarkerLayer(markers: points),
      ],
    );
  }

  Widget _buildFavorites() {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        scrollDirection: Axis.horizontal,
        itemCount: _favoritePlaces.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final place = _favoritePlaces[index];
          return ActionChip(
            backgroundColor: Colors.white,
            avatar: const Icon(
              Icons.place_outlined,
              size: 18,
              color: WassilPalette.teal,
            ),
            label: Text(place.name),
            onPressed: () => _moveTo(place),
          );
        },
      ),
    );
  }

  Widget _buildMapSelectionMarker() {
    if (_stage > 1) return const SizedBox.shrink();
    final color = _stage == 0 ? Colors.blue : Colors.deepOrange;
    final label = _stage == 0 ? 'حدد نقطة الانطلاق' : 'حدد وجهة الوصول';
    return IgnorePointer(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 42),
          child: AnimatedBuilder(
            animation: _markerPulse,
            builder: (context, child) => Transform.scale(
              scale: _markerPulse.value,
              child: child,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 8),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: WassilPalette.navy,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Icon(Icons.navigation_rounded, color: color, size: 42),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestPanel() {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.52;
    if (_stage == 0 || _stage == 1) {
      final selectingPickup = _stage == 0;
      return _panel(
        maxHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selectingPickup
                  ? 'وين نجيك؟ حرّك الخريطة وحدد موقعك'
                  : 'وين وجهتك؟ حرّك الخريطة وحدد المكان',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: WassilPalette.navy,
              ),
            ),
            if (!selectingPickup) ...[
              const SizedBox(height: 6),
              Text(
                'نقطة الانطلاق: $_pickupName',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loadingRoute
                  ? null
                  : selectingPickup
                      ? _confirmPickup
                      : _confirmDestination,
              icon: _loadingRoute
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      selectingPickup
                          ? Icons.my_location
                          : Icons.location_on,
                    ),
              label: Text(
                _loadingRoute
                    ? 'جارٍ حساب المسار...'
                    : selectingPickup
                        ? 'تأكيد نقطة الانطلاق'
                        : 'تأكيد الوجهة وعرض الأسعار',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: WassilPalette.navy,
                foregroundColor: WassilPalette.lime,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      );
    }
    if (_stage == 3 || _stage == 4) {
      return _panel(
        maxHeight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.search_rounded, color: WassilPalette.teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _stage == 3
                        ? 'بانتظار موافقة الكابتن القريب...'
                        : 'نتابع طلبك ونبحث عن كابتن قريب',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: WassilPalette.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('من $_pickupName إلى $_destinationName'),
            const SizedBox(height: 4),
            Text(
              '${_distanceKm.toStringAsFixed(1)} كم • ${_activeTrip?['fare_iqd'] ?? 0} د.ع',
              style: const TextStyle(
                color: WassilPalette.teal,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_stage == 3)
              OutlinedButton(
                onPressed: _cancelRide,
                child: const Text('إلغاء الطلب'),
              ),
            if (_stage == 3)
              FilledButton(
                onPressed: () => setState(() => _stage = 4),
                style: FilledButton.styleFrom(
                  backgroundColor: WassilPalette.navy,
                  foregroundColor: WassilPalette.lime,
                ),
                child: const Text('متابعة الرحلة'),
              )
            else
              OutlinedButton(
                onPressed: () => setState(() => _stage = 3),
                child: const Text('العودة إلى حالة الطلب'),
              ),
          ],
        ),
      );
    }

    return _panel(
      maxHeight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'المسافة ${_distanceKm.toStringAsFixed(1)} كم',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: WassilPalette.navy,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _couponController,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'كود الخصم',
              hintText: 'WASSIL30 أو WASSIL1000',
              prefixIcon: const Icon(Icons.confirmation_number_outlined),
              suffixIcon: _hasValidCoupon
                  ? const Icon(Icons.check_circle, color: WassilPalette.teal)
                  : null,
              helperText: _hasValidCoupon
                  ? _coupon == 'WASSIL30'
                      ? 'تم تفعيل خصم 30%'
                      : 'تم تفعيل خصم 1,000 د.ع'
                  : 'أدخل الكود لتحديث الأسعار فوراً',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 6),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _rideCategories.length,
            itemBuilder: (context, index) {
              final category = _rideCategories[index];
              final selected = _selectedCategory == index;
              final regularFare = category.fareForDistance(_distanceKm);
              final price = _priceFor(category);
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                color: selected ? WassilPalette.navy : Colors.white,
                child: ListTile(
                  dense: true,
                  onTap: () => setState(() => _selectedCategory = index),
                  leading: Icon(
                    category.icon,
                    color: selected ? WassilPalette.lime : WassilPalette.teal,
                  ),
                  title: Text(
                    category.name,
                    style: TextStyle(
                      color: selected ? Colors.white : WassilPalette.navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    category.description,
                    style: TextStyle(
                      color: selected ? Colors.white70 : Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$price د.ع',
                        style: TextStyle(
                          color: selected
                              ? WassilPalette.lime
                              : WassilPalette.navy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (_hasValidCoupon)
                        Text(
                          '$regularFare',
                          style: TextStyle(
                            color: selected ? Colors.white54 : Colors.black45,
                            fontSize: 10,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: _submitting ? null : _requestRide,
            style: FilledButton.styleFrom(
              backgroundColor: WassilPalette.lime,
              foregroundColor: WassilPalette.navy,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    'اطلب وصِل • ${_priceFor(_rideCategories[_selectedCategory])} د.ع',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _panel(double maxHeight, {required Widget child}) {
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: const BoxDecoration(
        color: WassilPalette.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12)],
      ),
      child: SingleChildScrollView(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: _buildMap()),
        if (_stage < 3)
          Positioned(top: 0, left: 0, right: 0, child: _buildFavorites()),
        _buildMapSelectionMarker(),
        if (_stage == 2 && _routePoints.isNotEmpty)
          Positioned(
            top: 12,
            left: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  'المسار • ${_distanceKm.toStringAsFixed(1)} كم',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.bottomCenter,
          child: _buildRequestPanel(),
        ),
        const Positioned(
          right: 8,
          bottom: 4,
          child: Text(
            '© OpenStreetMap contributors',
            style: TextStyle(
              fontSize: 9,
              color: WassilPalette.navy,
              backgroundColor: Colors.white70,
            ),
          ),
        ),
      ],
    );
  }
}

class TripsPage extends StatelessWidget {
  final List<Map<String, dynamic>> trips;

  const TripsPage({super.key, required this.trips});

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 56, color: WassilPalette.teal),
            SizedBox(height: 12),
            Text('ما عندك رحلات لحد الآن'),
            Text('رحلاتك القادمة راح تظهر هنا'),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: trips.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final trip = trips[index];
        final status = switch (trip['status']) {
          'completed' => 'مكتملة',
          'cancelled' => 'ملغاة',
          'accepted' => 'وافق الكابتن',
          _ => 'بانتظار كابتن',
        };
        return Card(
          color: Colors.white,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: WassilPalette.navy,
              child: Icon(Icons.local_taxi, color: WassilPalette.lime),
            ),
            title: Text(
              '${trip['pickup_area'] ?? 'الانطلاق'} ← ${trip['dropoff_area'] ?? 'الوجهة'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text('$status • ${trip['fare_iqd'] ?? 0} د.ع'),
          ),
        );
      },
    );
  }
}

class OffersPage extends StatelessWidget {
  final ValueChanged<String> onUseOffer;

  const OffersPage({super.key, required this.onUseOffer});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'عروض وصِل',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: WassilPalette.navy,
          ),
        ),
        const SizedBox(height: 12),
        _OfferCard(
          code: 'WASSIL30',
          title: 'خصم 30%',
          description: 'وفّر 30% على أجرة رحلتك القادمة.',
          onTap: () => onUseOffer('WASSIL30'),
        ),
        const SizedBox(height: 10),
        _OfferCard(
          code: 'WASSIL1000',
          title: 'خصم 1,000 دينار',
          description: 'خصم مباشر بقيمة ألف دينار على الرحلة.',
          onTap: () => onUseOffer('WASSIL1000'),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  final String code;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _OfferCard({
    required this.code,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: WassilPalette.navy,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: WassilPalette.lime,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(description, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    code,
                    style: const TextStyle(
                      color: WassilPalette.lime,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onTap,
                  child: const Text('استخدمه في طلب الرحلة'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AccountPage extends StatelessWidget {
  final String name;
  final String phone;
  final VoidCallback onSignOut;

  const AccountPage({
    super.key,
    required this.name,
    required this.phone,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 12),
        const CircleAvatar(
          radius: 42,
          backgroundColor: WassilPalette.navy,
          child: Icon(Icons.person, color: WassilPalette.lime, size: 44),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            name,
            style: const TextStyle(
              color: WassilPalette.navy,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Center(child: Text(phone, textDirection: TextDirection.ltr)),
        const SizedBox(height: 24),
        Card(
          color: Colors.white,
          child: const ListTile(
            leading: Icon(Icons.support_agent, color: WassilPalette.teal),
            title: Text('الدعم والمساعدة'),
            subtitle: Text('نحن هنا لمساعدتك في رحلتك'),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل الخروج'),
        ),
      ],
    );
  }
}
