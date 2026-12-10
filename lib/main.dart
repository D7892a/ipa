import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ضع رابط ومفتاح مشروعك من Supabase هنا
const String supabaseUrl = 'https://uaaxwivqzafevvqowdrx.supabase.co';
const String supabaseAnonKey = 'sb_publishable_PJ9gxCPkXIfbpkYphPh-Wg_MYGyL59Z';

bool get isSupabaseConfigured =>
    supabaseUrl.startsWith('https://') && supabaseAnonKey.length > 20;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (isSupabaseConfigured) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const WassilApp());
}

class WassilPalette {
  static const Color navy = Color(0xFF22313F);
  static const Color lime = Color(0xFFD9E838);
  static const Color teal = Color(0xFF1DB5B0);
  static const Color bg = Color(0xFFF4F5F0);
  static const Color card = Colors.white;
}

class WassilApp extends StatelessWidget {
  const WassilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
        appBarTheme: const AppBarTheme(
          backgroundColor: WassilPalette.navy,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: AuthGateScreen(),
      ),
    );
  }
}

// ============================================================================
// 1. شاشة تسجيل الدخول واختيار الحساب (زبون أو كابتن)
// ============================================================================
class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _carModelCtrl = TextEditingController(text: 'تويوتا كورولا - أبيض');
  final _plateCtrl = TextEditingController(text: 'ذي قار 58412');
  String _selectedRole = 'rider';
  bool _loading = false;

  Future<void> _enterApp() async {
    final name = _nameCtrl.text.trim().isEmpty ? 'مستخدم وصِل' : _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim().isEmpty ? '07800000000' : _phoneCtrl.text.trim();

    setState(() => _loading = true);
    String userId = 'local-${DateTime.now().millisecondsSinceEpoch}';

    if (isSupabaseConfigured) {
      try {
        final client = Supabase.instance.client;
        final existing = await client
            .from('users')
            .select()
            .eq('phone', phone)
            .maybeSingle();

        if (existing != null) {
          userId = existing['id'].toString();
        } else {
          final inserted = await client.from('users').insert({
            'full_name': name,
            'phone': phone,
            'password': 'otp_verified',
            'role': _selectedRole,
          }).select().single();
          userId = inserted['id'].toString();

          if (_selectedRole == 'driver') {
            await client.from('drivers').insert({
              'driver_id': userId,
              'car_model': _carModelCtrl.text.trim(),
              'plate_number': _plateCtrl.text.trim(),
              'is_online': false,
              'subscription_expires_at':
                  DateTime.now().add(const Duration(days: 14)).toIso8601String(),
              'total_earnings_iqd': 0,
            });
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم الدخول بالوضع المحلي: $e')),
          );
        }
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: MainHomeShell(
            userId: userId,
            userName: name,
            userPhone: phone,
            initialRole: _selectedRole,
            carModel: _carModelCtrl.text.trim(),
            plateNumber: _plateCtrl.text.trim(),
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
                  child: const Icon(Icons.local_taxi_rounded,
                      size: 48, color: WassilPalette.navy),
                ),
                const SizedBox(height: 14),
                const Text(
                  'وصِل | WASSIL',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.white),
                ),
                const Text(
                  'تكسي وتوصيل موظفين • اشتراك شهري 0% عمولة',
                  style: TextStyle(color: WassilPalette.lime, fontSize: 13),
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
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                              value: 'rider',
                              label: Text('زبون'),
                              icon: Icon(Icons.person)),
                          ButtonSegment(
                              value: 'driver',
                              label: Text('كابتن (0% عمولة)'),
                              icon: Icon(Icons.directions_car)),
                        ],
                        selected: {_selectedRole},
                        onSelectionChanged: (set) =>
                            setState(() => _selectedRole = set.first),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'الاسم الكامل',
                          prefixIcon: Icon(Icons.badge_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف (078xxxxxxxx)',
                          prefixIcon: Icon(Icons.phone_android),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (_selectedRole == 'driver') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _carModelCtrl,
                          decoration: const InputDecoration(
                            labelText: 'نوع ولون السيارة',
                            prefixIcon: Icon(Icons.directions_car_filled),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _plateCtrl,
                          decoration: const InputDecoration(
                            labelText: 'رقم اللوحة',
                            prefixIcon: Icon(Icons.pin_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: WassilPalette.lime,
                          foregroundColor: WassilPalette.navy,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _loading ? null : _enterApp,
                        child: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('دخول إلى التطبيق',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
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

// ============================================================================
// 2. الهيكل الرئيسي والتبديل بين واجهة الزبون والكابتن ولوحة الإدارة
// ============================================================================
class MainHomeShell extends StatefulWidget {
  final String userId;
  final String userName;
  final String userPhone;
  final String initialRole;
  final String carModel;
  final String plateNumber;

  const MainHomeShell({
    super.key,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.initialRole,
    required this.carModel,
    required this.plateNumber,
  });

  @override
  State<MainHomeShell> createState() => _MainHomeShellState();
}

class _MainHomeShellState extends State<MainHomeShell> {
  late int _tabIndex;
  DateTime _subExpiresAt = DateTime.now().add(const Duration(days: 26));
  int _captainEarnings = 24000;
  final List<Map<String, dynamic>> _localTrips = [];

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialRole == 'driver' ? 1 : 0;
  }

  bool get _isSubActive => _subExpiresAt.isAfter(DateTime.now());
  int get _daysRemaining =>
      _isSubActive ? _subExpiresAt.difference(DateTime.now()).inDays : 0;

  Future<void> _renewSubscription(int days) async {
    final newExpiry = days > 0
        ? DateTime.now().add(Duration(days: days))
        : DateTime.now().subtract(const Duration(minutes: 5));

    setState(() => _subExpiresAt = newExpiry);

    if (isSupabaseConfigured) {
      await Supabase.instance.client.from('drivers').update({
        'subscription_expires_at': newExpiry.toIso8601String(),
        'is_online': days > 0,
      }).eq('driver_id', widget.userId);
    }
  }

  void _openAdminPin() {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('لوحة الإدارة السرية'),
          content: TextField(
            controller: pinCtrl,
            keyboardType: TextInputType.number,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'أدخل رمز الإدارة (2027)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: WassilPalette.navy,
                foregroundColor: WassilPalette.lime,
              ),
              onPressed: () {
                if (pinCtrl.text.trim() == '2027') {
                  Navigator.pop(ctx);
                  _showAdminSheet();
                }
              },
              child: const Text('دخول'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAdminSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'إدارة اشتراكات الكباتن (صفر عمولة)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'الكابتن: ${widget.userName} • الحالة: ${_isSubActive ? "فعّال ($_daysRemaining يوم)" : "منتهي"}',
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: WassilPalette.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  _renewSubscription(30);
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.verified),
                label: const Text('تفعيل باقة شهرية (30 يوم - 35,000 د.ع)'),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: WassilPalette.navy,
                  foregroundColor: WassilPalette.lime,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  _renewSubscription(7);
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.date_range),
                label: const Text('تفعيل باقة أسبوعية (7 أيام - 10,000 د.ع)'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () {
                  _renewSubscription(0);
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.block),
                label: const Text('إنهاء الاشتراك حالياً'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: _openAdminPin,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on, color: WassilPalette.lime),
              SizedBox(width: 6),
              Text('وصِل | WASSIL', style: TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'إدارة الاشتراكات',
            icon: const Icon(Icons.admin_panel_settings, color: WassilPalette.lime),
            onPressed: _openAdminPin,
          ),
        ],
      ),
      body: _tabIndex == 0
          ? RiderDashboard(
              riderId: widget.userId,
              localTrips: _localTrips,
              onTripCreated: (trip) => setState(() => _localTrips.insert(0, trip)),
              onTripFinished: (fare) =>
                  setState(() => _captainEarnings += fare),
            )
          : CaptainDashboard(
              driverId: widget.userId,
              driverName: widget.userName,
              carInfo: '${widget.carModel} • ${widget.plateNumber}',
              isSubActive: _isSubActive,
              daysLeft: _daysRemaining,
              totalEarnings: _captainEarnings,
              localTrips: _localTrips,
              onAcceptTrip: (index, fare) {
                setState(() {
                  _localTrips[index]['status'] = 'completed';
                  _captainEarnings += fare;
                });
              },
              onRequestRenew: _showAdminSheet,
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.local_taxi_outlined),
              selectedIcon: Icon(Icons.local_taxi),
              label: 'الزبون'),
          NavigationDestination(
              icon: Icon(Icons.verified_user_outlined),
              selectedIcon: Icon(Icons.verified_user),
              label: 'الكابتن (0% عمولة)'),
        ],
      ),
    );
  }
}

// ============================================================================
// 3. واجهة الزبون: الخريطة التفاعلية، اختيار الخدمة، وتتبع الرحلة
// ============================================================================
class RiderDashboard extends StatefulWidget {
  final String riderId;
  final List<Map<String, dynamic>> localTrips;
  final ValueChanged<Map<String, dynamic>> onTripCreated;
  final ValueChanged<int> onTripFinished;

  const RiderDashboard({
    super.key,
    required this.riderId,
    required this.localTrips,
    required this.onTripCreated,
    required this.onTripFinished,
  });

  @override
  State<RiderDashboard> createState() => _RiderDashboardState();
}

class _RiderDashboardState extends State<RiderDashboard> {
  final List<String> _areas = [
    'حي الحسين',
    'شارع الحبوبي',
    'المنصورية',
    'صوب الشامية',
    'حي أور',
    'كلية مزايا الجامعة',
    'سوق الثورة',
  ];

  String _pickup = 'حي الحسين';
  String _dropoff = 'شارع الحبوبي';
  String _service = 'تكسي يومي';
  int _baseFare = 3000;
  bool _promoActive = true;
  bool _isTracking = false;

  int get _finalFare => _promoActive ? (_baseFare * 0.7).round() : _baseFare;

  Future<void> _bookTrip() async {
    final tripData = {
      'rider_id': widget.riderId,
      'pickup_area': _pickup,
      'dropoff_area': _dropoff,
      'fare_iqd': _finalFare,
      'status': 'searching',
    };

    if (isSupabaseConfigured) {
      await Supabase.instance.client.from('trips').insert(tripData);
    }

    widget.onTripCreated(tripData);
    setState(() => _isTracking = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_isTracking) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 190,
              decoration: BoxDecoration(
                color: WassilPalette.navy,
                borderRadius: BorderRadius.circular(20),
              ),
              child: CustomPaint(
                painter: RouteMapPainter(),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: WassilPalette.lime,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'الكابتن بالطريق إليك • 3 دقائق',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: WassilPalette.navy),
                        ),
                      ),
                      Text(
                        'من $_pickup ➔ إلى $_dropoff',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: WassilPalette.navy,
                        child: Icon(Icons.person, color: WassilPalette.lime),
                      ),
                      title: Text('الكابتن: محمد جاسم',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('تويوتا كورولا • ذي قار 5832'),
                      trailing: Text('4.9 ★',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('المبلغ الكامل للكابتن (0% استقطاع):'),
                        Text('$_finalFare د.ع',
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: WassilPalette.teal)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: WassilPalette.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                widget.onTripFinished(_finalFare);
                setState(() => _isTracking = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'اكتملت الرحلة! استلم الكابتن $_finalFare د.ع صافية 100%'),
                  ),
                );
              },
              child: const Text('إتمام الرحلة والوصول',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: WassilPalette.navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'خصم 30% على مشاوير الدوام',
                        style: TextStyle(
                            color: WassilPalette.lime,
                            fontSize: 17,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () =>
                            setState(() => _promoActive = !_promoActive),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _promoActive
                                ? WassilPalette.lime
                                : Colors.white24,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _promoActive
                                ? 'كود WASSIL30 مُفعّل ✓'
                                : 'اضغط لتفعيل WASSIL30',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _promoActive
                                  ? WassilPalette.navy
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.local_taxi_rounded,
                    color: WassilPalette.lime, size: 52),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _pickup,
                    decoration: const InputDecoration(
                      labelText: 'نقطة الانطلاق',
                      prefixIcon:
                          Icon(Icons.my_location, color: WassilPalette.teal),
                      border: OutlineInputBorder(),
                    ),
                    items: _areas
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(() => _pickup = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _dropoff,
                    decoration: const InputDecoration(
                      labelText: 'وجهة الوصول',
                      prefixIcon:
                          Icon(Icons.location_on, color: Colors.redAccent),
                      border: OutlineInputBorder(),
                    ),
                    items: _areas
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(() => _dropoff = v!),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text('اختر فئة الرحلة:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          _buildTierCard('تكسي يومي', 'سعر اقتصادي داخل المدينة', 3000),
          _buildTierCard('توصيل موظفين وطلاب', 'خطوط صباحية ومسائية', 4000),
          _buildTierCard('رحلة VIP مكيفة', 'سيارات حديثة ومريحة', 5000),
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WassilPalette.lime,
              foregroundColor: WassilPalette.navy,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _bookTrip,
            child: Text(
              'تأكيد طلب وصِل ($_finalFare د.ع)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTierCard(String title, String subtitle, int price) {
    final selected = _service == title;
    return Card(
      color: selected ? WassilPalette.navy : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        onTap: () => setState(() {
          _service = title;
          _baseFare = price;
        }),
        title: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : WassilPalette.navy)),
        subtitle: Text(subtitle,
            style: TextStyle(
                color: selected ? Colors.white70 : Colors.black54)),
        trailing: Text('$price د.ع',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: selected ? WassilPalette.lime : WassilPalette.navy)),
      ),
    );
  }
}

// ============================================================================
// 4. واجهة الكابتن: الاشتراك الشهري، صفر عمولة، واستقبال الطلبات الحية
// ============================================================================
class CaptainDashboard extends StatefulWidget {
  final String driverId;
  final String driverName;
  final String carInfo;
  final bool isSubActive;
  final int daysLeft;
  final int totalEarnings;
  final List<Map<String, dynamic>> localTrips;
  final void Function(int index, int fare) onAcceptTrip;
  final VoidCallback onRequestRenew;

  const CaptainDashboard({
    super.key,
    required this.driverId,
    required this.driverName,
    required this.carInfo,
    required this.isSubActive,
    required this.daysLeft,
    required this.totalEarnings,
    required this.localTrips,
    required this.onAcceptTrip,
    required this.onRequestRenew,
  });

  @override
  State<CaptainDashboard> createState() => _CaptainDashboardState();
}

class _CaptainDashboardState extends State<CaptainDashboard> {
  bool _isOnline = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.isSubActive && _isOnline) _isOnline = false;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: widget.isSubActive
                  ? WassilPalette.navy
                  : Colors.red.shade900,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.isSubActive
                          ? 'اشتراكك الشهري فعّال'
                          : 'انتهى اشتراكك الشهري!',
                      style: const TextStyle(
                          color: WassilPalette.lime,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: WassilPalette.teal,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('عمولة 0%',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.isSubActive
                      ? 'متبقي ${widget.daysLeft} يوم — كل رحلة بـ 2,000 أو 4,000 تاخذها كاملة 100%.'
                      : 'جدد باقتك الشهرية (35,000 د.ع) لاستقبال الطلبات بدون أي استقطاع.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: Colors.white,
            child: SwitchListTile(
              title: Text(
                _isOnline ? 'متصل الآن وتستقبل الطلبات' : 'غير متصل',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(widget.carInfo),
              activeColor: WassilPalette.teal,
              value: _isOnline,
              onChanged: (val) async {
                if (val && !widget.isSubActive) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: Colors.red,
                      content: Text('انتهى اشتراكك! يرجى التجديد أولاً'),
                    ),
                  );
                  return;
                }
                setState(() => _isOnline = val);
                if (isSupabaseConfigured) {
                  await Supabase.instance.client
                      .from('drivers')
                      .update({'is_online': val}).eq('driver_id', widget.driverId);
                }
              },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: Colors.white,
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: WassilPalette.bg,
                child: Icon(Icons.payments, color: WassilPalette.teal),
              ),
              title: const Text('أرباحك النقدية اليوم (صافية 100%)'),
              subtitle: const Text('لا يوجد أي استقطاع من التطبيق'),
              trailing: Text(
                '${widget.totalEarnings} د.ع',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: WassilPalette.navy),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('الطلبات المتاحة القريبة:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 6),
          Expanded(
            child: !_isOnline
                ? const Center(
                    child: Text('فعّل زر الاتصال بالأعلى لاستقبال رحلات الزبائن'),
                  )
                : widget.localTrips.isEmpty
                    ? const Center(child: Text('بانتظار طلبات جديدة...'))
                    : ListView.builder(
                        itemCount: widget.localTrips.length,
                        itemBuilder: (ctx, i) {
                          final trip = widget.localTrips[i];
                          final fare = trip['fare_iqd'] as int;
                          final done = trip['status'] == 'completed';
                          return Card(
                            color: Colors.white,
                            child: ListTile(
                              title: Text(
                                '${trip['pickup_area']} ➔ ${trip['dropoff_area']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text('أجرة صافية للكابتن: $fare د.ع'),
                              trailing: done
                                  ? const Chip(label: Text('مكتملة ✓'))
                                  : ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: WassilPalette.lime,
                                        foregroundColor: WassilPalette.navy,
                                      ),
                                      onPressed: () =>
                                          widget.onAcceptTrip(i, fare),
                                      child: const Text('قبول'),
                                    ),
                            ),
                          );
                        },
                      ),
          ),
          OutlinedButton.icon(
            onPressed: widget.onRequestRenew,
            icon: const Icon(Icons.autorenew),
            label: const Text('إدارة وتجديد الاشتراك الشهري'),
          ),
        ],
      ),
    );
  }
}

class RouteMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1;

    for (double x = 0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final routePaint = Paint()
      ..color = WassilPalette.lime
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(size.width * 0.2, size.height * 0.72)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.25,
          size.width * 0.82, size.height * 0.45);
    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
