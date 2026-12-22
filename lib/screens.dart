import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:signature/signature.dart';

import 'api.dart';
import 'app_settings.dart';
import 'assignment_alerts.dart';
import 'driver_photo.dart';
import 'driver_actions.dart';
import 'driver_models.dart';
import 'earnings.dart';
import 'location_tracker.dart';
import 'navigation.dart';
import 'offline_queue.dart';
import 'trip_workflow.dart';
import 'trip_documents.dart';
import 'ui.dart';

String explain(Object error) => error is ApiFailure ? error.message : error.toString();

Future<T?> push<T>(BuildContext context, Widget screen) => Navigator.push<T>(context, MaterialPageRoute(builder: (_) => screen));

// ─── Sign in ─────────────────────────────────────────────────────────────────

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.api, required this.onSignedIn});
  final DriverApi api;
  final VoidCallback onSignedIn;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool showPassword = false;
  String? error;
  List<Map<String, dynamic>> companies = [];

  Future<void> signIn() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) { setState(() => error = 'Enter your email and password'); return; }
    setState(() { busy = true; error = null; });
    try {
      companies = await widget.api.login(email.text, password.text);
      companies = companies.where((item) => item['available'] == true).toList();
      if (companies.isEmpty) throw const ApiFailure('No active company available', 403);
      if (companies.length == 1) await openCompany(companies.first);
    } catch (e) { error = explain(e); }
    if (mounted) setState(() => busy = false);
  }

  Future<void> openCompany(Map<String, dynamic> company) async {
    try {
      await widget.api.selectCompany(company['companyId'] as int);
      await widget.api.get('/driver/me');
      widget.onSignedIn();
    } catch (e) {
      await widget.api.logout();
      companies = [];
      error = explain(e);
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Dark header, as on the website's closing card
        Container(
          decoration: BoxDecoration(color: p.hero, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24))),
          child: SafeArea(bottom: false, child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const LogoMark(size: 34),
                const SizedBox(width: 10),
                Text('TMS Driver', style: TextStyle(fontFamily: fontDisplay, color: p.heroInk, fontWeight: FontWeight.w600, fontSize: 17, letterSpacing: -0.2)),
              ]),
              const SizedBox(height: 32),
              Text.rich(TextSpan(children: [
                TextSpan(text: 'Trips, deliveries and payments. ', style: TextStyle(color: p.heroInk)),
                TextSpan(text: 'In one place.', style: TextStyle(color: p.accent)),
              ]), style: const TextStyle(fontFamily: fontDisplay, fontSize: 26, fontWeight: FontWeight.w600, height: 1.2, letterSpacing: -0.3)),
              const SizedBox(height: 10),
              Text('Proof of delivery, expenses and live location. Works offline.', style: TextStyle(color: p.heroMuted, fontSize: 14, height: 1.45)),
            ]),
          )),
        ),
        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: companies.isEmpty ? _signInForm(context) : _companyPicker(context)),
        ))),
      ])),
    );
  }

  List<Widget> _signInForm(BuildContext context) => [
    Text('Sign in', style: context.text.headlineSmall),
    const SizedBox(height: 4),
    Text('Use the driver account your TMS office created.', style: context.text.bodySmall),
    const SizedBox(height: 20),
    AutofillGroup(child: Column(children: [
      TextField(
        controller: email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline_rounded)),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: password, obscureText: !showPassword, autofillHints: const [AutofillHints.password], textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline_rounded),
          suffixIcon: IconButton(
            tooltip: showPassword ? 'Hide password' : 'Show password',
            onPressed: () => setState(() => showPassword = !showPassword),
            icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          ),
        ),
        onSubmitted: (_) => signIn(),
      ),
    ])),
    if (error != null) Padding(padding: const EdgeInsets.only(top: 14), child: NoticeCard(icon: Icons.error_outline_rounded, title: error!, error: true)),
    const SizedBox(height: 20),
    PrimaryButton(label: 'Sign in', busyLabel: 'Signing in…', busy: busy, onPressed: signIn),
    if (kDebugMode) ...[
      const SizedBox(height: 20),
      AppCard(
        onTap: busy ? null : () { email.text = 'driver@demo.test'; password.text = 'Demo@1234'; signIn(); },
        child: Row(children: [
          const IconBadge(Icons.science_outlined),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Use demo login', style: context.text.titleMedium),
            Text('Demo Roadways · Vikram Singh', style: context.text.bodySmall),
          ])),
          Icon(Icons.chevron_right_rounded, color: context.palette.muted),
        ]),
      ),
    ],
    const SizedBox(height: 20),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.lock_rounded, size: 14, color: context.palette.muted),
      const SizedBox(width: 6),
      Text('Secure sign-in · data stays on this phone', style: context.text.bodySmall),
    ]),
  ];

  List<Widget> _companyPicker(BuildContext context) => [
    Text('Choose company', style: context.text.headlineSmall),
    const SizedBox(height: 4),
    Text('Your account works with more than one transporter.', style: context.text.bodySmall),
    const SizedBox(height: 18),
    if (error != null) NoticeCard(icon: Icons.error_outline_rounded, title: error!, error: true),
    GroupCard(children: [
      for (final company in companies) ListRow(
        icon: Icons.apartment_rounded,
        title: company['name'] as String? ?? 'Company',
        subtitle: company['code'] as String?,
        trailing: busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.chevron_right_rounded, color: context.palette.muted),
        onTap: busy ? null : () async { setState(() => busy = true); await openCompany(company); if (mounted) setState(() => busy = false); },
      ),
    ]),
    TextButton.icon(
      onPressed: busy ? null : () async {
        await widget.api.logout();
        if (mounted) setState(() { companies = []; error = null; });
      },
      icon: const Icon(Icons.arrow_back_rounded), label: const Text('Use another account'),
    ),
  ];
}

// ─── Home ────────────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api, required this.queue, required this.tracker, required this.settings, required this.onLogout});
  final DriverApi api;
  final OfflineQueue queue;
  final LocationTracker tracker;
  final AppSettings settings;
  final Future<void> Function() onLogout;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<DriverTrip> trips = [];
  bool loading = true;
  bool refreshing = false;
  String? error;
  String driverName = 'Driver';
  String? licenseExpiry;
  bool showPast = false;
  late final AssignmentAlerts alerts = AssignmentAlerts(widget.api.storage);
  late final Future<void> alertsReady = alerts.initialize().catchError((Object _) {});
  Timer? refreshTimer;
  StreamSubscription<List<ConnectivityResult>>? connectivity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    connectivity = Connectivity().onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) load();
    });
    refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) => load(silent: true));
    load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    refreshTimer?.cancel();
    connectivity?.cancel();
    super.dispose();
  }

  Future<void> load({bool silent = false}) async {
    if (refreshing) return;
    refreshing = true;
    if (mounted && !silent) setState(() { loading = true; error = null; });
    try {
      await widget.queue.sync();
      final me = Map<String, dynamic>.from(await widget.api.get('/driver/me') as Map);
      driverName = me['name'] as String? ?? 'Driver';
      licenseExpiry = me['licenseExpiry'] as String?;
      final data = await widget.api.get('/driver/trips') as List<dynamic>;
      await alertsReady;
      final fresh = await alerts.checkTrips(data);
      await widget.api.storage.write(key: 'cachedTrips', value: jsonEncode(data));
      trips = data.map((item) => DriverTrip(Map<String, dynamic>.from(item as Map))).toList();
      error = null;
      if (fresh.isNotEmpty && mounted) showMessage(context, '${fresh.length} new trip assignment${fresh.length == 1 ? '' : 's'}');
    } catch (e) {
      final cached = e is ApiFailure ? null : await widget.api.storage.read(key: 'cachedTrips');
      if (cached != null) {
        trips = (jsonDecode(cached) as List).map((item) => DriverTrip(Map<String, dynamic>.from(item as Map))).toList();
        error = 'Offline: showing saved trips';
      } else { error = explain(e); }
    }
    refreshing = false;
    if (mounted) setState(() => loading = false);
  }

  Future<void> confirmLogout() async {
    final pending = widget.queue.pending.length;
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      icon: Icon(Icons.logout_rounded, color: pending == 0 ? context.palette.ink : context.palette.danger),
      title: const Text('Sign out?'),
      content: Text(pending == 0
          ? 'Saved trips and documents will be removed from this phone.'
          : '$pending unsent submission${pending == 1 ? '' : 's'} will be deleted and never reach the office. Sync first if you can.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay signed in')),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: context.palette.danger),
          child: const Text('Sign out'),
        ),
      ],
    ));
    if (ok == true) await widget.onLogout();
  }

  Future<void> openTrip(DriverTrip trip) async {
    await push(context, TripScreen(trip: trip, api: widget.api, queue: widget.queue, tracker: widget.tracker));
    if (mounted) load();
  }

  String get greeting {
    final hour = DateTime.now().hour;
    return hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final past = trips.where((trip) => trip.past).toList();
    final current = trips.where((trip) => !trip.past).toList();
    final shown = showPast ? past : current;
    final licence = licenceWarning(licenseExpiry, DateTime.now());
    final focus = current.where((t) => t.active).firstOrNull ?? current.where((t) => t.status == 'Planned').firstOrNull;
    final pending = widget.queue.pending;
    final firstName = driverName.trim().split(' ').first;

    return Scaffold(
      body: SafeArea(child: RefreshIndicator(onRefresh: load, child: ListView(padding: pagePadding, children: [
        // Header
        Row(children: [
          const LogoMark(size: 32),
          const SizedBox(width: 10),
          Expanded(child: Text('TMS Driver', style: context.text.titleLarge?.copyWith(fontSize: 17))),
          IconButton(
            tooltip: 'Sync now', onPressed: loading ? null : load,
            icon: loading ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4)) : const Icon(Icons.sync_rounded),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account',
            offset: const Offset(0, 48),
            onSelected: (value) {
              if (value == 'settings') push(context, SettingsScreen(settings: widget.settings));
              if (value == 'logout') confirmLogout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(driverName, style: context.text.titleSmall)),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'settings', child: ListTile(leading: Icon(Icons.tune_rounded), title: Text('Display settings'), contentPadding: EdgeInsets.zero)),
              PopupMenuItem(value: 'logout', child: ListTile(leading: Icon(Icons.logout_rounded, color: p.danger), title: Text('Sign out', style: TextStyle(color: p.danger)), contentPadding: EdgeInsets.zero)),
            ],
            child: CircleAvatar(
              radius: 17, backgroundColor: p.button,
              child: Text(firstName.isEmpty ? 'D' : firstName[0].toUpperCase(), style: TextStyle(color: p.buttonInk, fontWeight: FontWeight.w600, fontSize: 14)),
            ),
          ),
        ]),
        const SizedBox(height: 24),
        Text('$greeting, $firstName', style: context.text.headlineSmall),
        const SizedBox(height: 2),
        Text(trips.isEmpty ? 'No trips assigned right now' : '${current.length} current trip${current.length == 1 ? '' : 's'} · ${pending.isEmpty ? 'all changes synced' : '${pending.length} waiting to sync'}', style: context.text.bodySmall),
        const SizedBox(height: 18),

        if (licence != null) NoticeCard(icon: Icons.badge_outlined, title: licence, message: 'Renew your driving licence and tell the office.', error: licence.contains('expired')),
        if (pending.isNotEmpty) NoticeCard(
          icon: Icons.cloud_upload_outlined,
          tone: pending.any((item) => item.error != null) ? Tone.danger : Tone.warn,
          title: '${pending.length} submission${pending.length == 1 ? '' : 's'} waiting',
          message: pending.any((item) => item.error != null) ? 'Some need review. Tap to inspect.' : 'Will send when connection returns.',
          action: () async { await push(context, PendingScreen(queue: widget.queue)); if (mounted) load(); },
        ),
        if (error != null) NoticeCard(
          icon: error!.startsWith('Offline') ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
          title: error!, error: !error!.startsWith('Offline'),
          message: 'Tap to try again.', action: load,
        ),

        if (focus != null) _FocusTripCard(trip: focus, onOpen: () => openTrip(focus)),

        GroupCard(children: [
          ListRow(
            icon: Icons.account_balance_wallet_outlined, title: 'Earnings & advances', subtitle: 'Balance, settlements, advances',
            onTap: () => push(context, EarningsScreen(api: widget.api, queue: widget.queue, trips: trips)),
          ),
          ListRow(
            icon: Icons.cloud_sync_outlined, title: 'Saved submissions',
            subtitle: pending.isEmpty ? 'Everything is synced' : '${pending.length} waiting to send',
            trailing: pending.isEmpty ? null : StatusPill('${pending.length}', tone: Tone.warn),
            onTap: () async { await push(context, PendingScreen(queue: widget.queue)); if (mounted) load(); },
          ),
        ]),

        SectionTitle('My trips', caption: '${trips.where((trip) => trip.active).length} on route · ${trips.length} total'),
        SegmentToggle<bool>(
          options: {false: 'Current (${current.length})', true: 'Past (${past.length})'},
          value: showPast, onChanged: (value) => setState(() => showPast = value),
        ),
        const SizedBox(height: 14),
        if (loading && trips.isEmpty) const LoadingBlock(),
        if (!loading && shown.isEmpty) EmptyState(
          icon: Icons.route_outlined,
          title: showPast ? 'No completed trips yet' : 'No trips assigned yet',
          message: showPast ? 'Finished trips appear here.' : 'Trips from your office appear here. Pull down to refresh.',
        ),
        for (final trip in shown) TripCard(trip: trip, onTap: () => openTrip(trip)),
      ]))),
    );
  }
}

/// Dark card for the trip that needs attention now.
class _FocusTripCard extends StatelessWidget {
  const _FocusTripCard({required this.trip, required this.onOpen});
  final DriverTrip trip;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.hero, borderRadius: BorderRadius.circular(radiusHero),
        child: InkWell(
          onTap: onOpen, borderRadius: BorderRadius.circular(radiusHero),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (trip.active) ...[
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                ],
                Eyebrow(trip.active ? 'On route now' : 'Next trip', color: p.accent),
                const Spacer(),
                Text(trip.number, style: TextStyle(color: p.heroMuted, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 16),
              RouteLine(route: trip.route, onDark: true, large: true),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: InfoLine(icon: Icons.local_shipping_outlined, text: trip.vehicle.isEmpty ? 'Vehicle pending' : trip.vehicle, color: p.heroMuted)),
                const SizedBox(width: 8),
                Expanded(child: InfoLine(icon: Icons.inventory_2_outlined, text: '${trip.totalLrs} consignment${trip.totalLrs == 1 ? '' : 's'}', color: p.heroMuted)),
              ]),
              const SizedBox(height: 18),
              Container(
                height: 46,
                decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(radiusControl)),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('Open trip', style: TextStyle(color: Color(0xFF0E1A2B), fontWeight: FontWeight.w600, fontSize: 15)),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: Color(0xFF0E1A2B), size: 18),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, required this.onTap});
  final DriverTrip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(trip.number, style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2))),
        const SizedBox(width: 8),
        StatusPill(trip.status),
      ]),
      const SizedBox(height: 14),
      RouteLine(route: trip.route),
      const SizedBox(height: 14),
      Divider(color: context.palette.line),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: InfoLine(icon: Icons.local_shipping_outlined, text: trip.vehicle.isEmpty ? 'Vehicle pending' : trip.vehicle)),
        Expanded(child: InfoLine(icon: Icons.event_outlined, text: trip.date)),
        Text('${trip.totalLrs} LR', style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
        Icon(Icons.chevron_right_rounded, color: context.palette.muted, size: 20),
      ]),
    ]),
  );
}

// ─── Saved submissions ───────────────────────────────────────────────────────

class PendingScreen extends StatefulWidget {
  const PendingScreen({super.key, required this.queue});
  final OfflineQueue queue;
  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  bool busy = false;

  Future<void> retry() async {
    setState(() => busy = true);
    await widget.queue.retryFailures();
    if (mounted) setState(() => busy = false);
  }

  Future<void> discard(PendingCommand command) async {
    final discard = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Discard saved submission?'),
      content: const Text('This item and its photo will be removed from this phone. It will not be sent.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
        TextButton(style: TextButton.styleFrom(foregroundColor: context.palette.danger), onPressed: () => Navigator.pop(context, true), child: const Text('Discard')),
      ],
    ));
    if (discard != true) return;
    await widget.queue.remove(command);
    if (mounted) setState(() {});
  }

  (String, IconData) _describe(PendingCommand command) {
    if (command.path.endsWith('/pods')) return ('Proof of delivery', Icons.assignment_turned_in_outlined);
    if (command.path.endsWith('/advances')) return ('Advance request', Icons.request_quote_outlined);
    if (command.path.endsWith('/events')) return command.body['eventType'] == 'issue' ? ('Trip issue', Icons.report_problem_outlined) : ('Trip progress', Icons.route_outlined);
    if (command.path.endsWith('/pretrip-check')) return ('Vehicle check', Icons.fact_check_outlined);
    if (command.path.endsWith('/sos')) return ('Emergency SOS', Icons.sos_rounded);
    return ('Expense claim', Icons.receipt_long_outlined);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.queue.pending;
    return Scaffold(
      appBar: AppBar(title: const Text('Saved submissions')),
      bottomNavigationBar: items.isEmpty ? null : BottomActionBar(children: [
        PrimaryButton(label: 'Retry all', busyLabel: 'Syncing…', busy: busy, onPressed: retry, icon: Icons.sync_rounded),
      ]),
      body: ListView(padding: pagePadding, children: [
        const PageIntro(eyebrow: 'Offline queue', title: 'Waiting to send', message: 'Items saved on this phone until network returns or office review.'),
        if (items.isEmpty) const EmptyState(icon: Icons.cloud_done_outlined, title: 'Everything is synced', message: 'Nothing waiting on this phone.'),
        for (final command in items) Builder(builder: (context) {
          final (title, icon) = _describe(command);
          final failed = command.error != null;
          return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconBadge(icon, tone: failed ? Tone.danger : Tone.warn),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.text.titleMedium),
                Text(command.error ?? 'Waiting for connection', style: context.text.bodySmall?.copyWith(color: failed ? context.palette.danger : null)),
              ])),
            ]),
            if (failed) Align(alignment: Alignment.centerRight, child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: context.palette.danger),
              onPressed: busy ? null : () => discard(command),
              icon: const Icon(Icons.delete_outline_rounded), label: const Text('Discard'),
            )),
          ]));
        }),
      ]),
    );
  }
}

// ─── Trip ────────────────────────────────────────────────────────────────────

class TripScreen extends StatefulWidget {
  const TripScreen({super.key, required this.trip, required this.api, required this.queue, required this.tracker});
  final DriverTrip trip;
  final DriverApi api;
  final OfflineQueue queue;
  final LocationTracker tracker;
  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  late final DocumentCache documentsCache = DocumentCache(widget.api);
  Map<String, dynamic>? detail;
  String? error;
  bool loading = true;
  bool sendingStage = false;

  @override
  void initState() { super.initState(); widget.tracker.addListener(_changed); load(); }
  void _changed() { if (mounted) setState(() {}); }
  @override
  void dispose() { widget.tracker.removeListener(_changed); super.dispose(); }

  Future<void> load() async {
    if (mounted) setState(() => loading = true);
    try {
      detail = Map<String, dynamic>.from(await widget.api.get('/driver/trips/${widget.trip.id}') as Map);
      await widget.api.storage.write(key: 'trip-${widget.trip.id}', value: jsonEncode(detail));
      unawaited(documentsCache.sync(widget.trip.id, detail!));
      if (detail?['status'] != 'Dispatched' && widget.tracker.tripId == widget.trip.id) await widget.tracker.stop();
      _syncTracker();
      error = null;
    } catch (e) {
      final cached = e is ApiFailure ? null : await widget.api.storage.read(key: 'trip-${widget.trip.id}');
      if (cached != null) { detail = Map<String, dynamic>.from(jsonDecode(cached) as Map); error = 'Offline: showing saved trip'; }
      else { error = explain(e); }
    }
    if (mounted) setState(() => loading = false);
  }

  Map<String, dynamic>? _stop(String key) => detail?[key] is Map ? Map<String, dynamic>.from(detail![key] as Map) : null;

  /// Progress events already recorded on the server or waiting in the offline queue.
  Set<String> _doneEvents() => {
    for (final event in (detail?['events'] as List? ?? [])) '${(event as Map)['eventType']}',
    for (final item in widget.queue.pending.where((item) => item.path == '/driver/trips/${widget.trip.id}/events')) '${item.body['eventType']}',
  };

  void _syncTracker() => widget.tracker.updateTrip(widget.trip.id, origin: _stop('origin'), destination: _stop('destination'), doneEvents: _doneEvents());

  String _drivingTime() {
    final driving = widget.tracker.clock.drivingFor(DateTime.now());
    return '${driving.inHours} h ${driving.inMinutes.remainder(60)} min';
  }

  Future<void> tracking() async {
    try {
      if (widget.tracker.tripId == widget.trip.id) { await widget.tracker.stop(); }
      else {
        final destination = detail?['destination'];
        if (destination is! Map) throw const ApiFailure('Trip destination unavailable', 0);
        await widget.tracker.start(widget.trip.id, origin: _stop('origin'), destination: _stop('destination'), doneEvents: _doneEvents());
        await openDirections(Map<String, dynamic>.from(destination));
      }
    } catch (e) { if (mounted) showMessage(context, explain(e)); }
  }

  Future<void> openAndReload(Widget screen) async { await push(context, screen); if (mounted) load(); }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final lrs = (detail?['lrs'] as List? ?? []).map((item) => DriverLr(Map<String, dynamic>.from(item as Map))).toList();
    final events = (detail?['events'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)).toList();
    final currentTrip = detail == null ? widget.trip : DriverTrip(detail!);
    final status = currentTrip.status;
    final closed = status == 'Completed' || status == 'Cancelled';
    final next = detail == null ? null : nextTripStage(tripId: widget.trip.id, status: status, events: events, queue: widget.queue);
    final sharing = widget.tracker.tripId == widget.trip.id;
    final checks = events.where((event) => event['eventType'] == 'pretrip_check').toList();
    final issues = events.where((event) => event['eventType'] == 'issue').toList();
    final officePhone = (detail?['officeContact'] as Map?)?['phone'] as String?;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.trip.number),
        actions: [IconButton(tooltip: 'Refresh', onPressed: loading ? null : load, icon: const Icon(Icons.refresh_rounded))],
        bottom: loading && detail != null ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator(minHeight: 3)) : null,
      ),
      bottomNavigationBar: next == null ? null : BottomActionBar(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Text('NEXT STEP · ${tripEventLabel(next).toUpperCase()}', style: context.text.labelMedium?.copyWith(color: p.accentInk)),
        ),
        PrimaryButton(
          label: tripEventAction(next), busy: sendingStage, busyLabel: 'Sending…', icon: Icons.check_rounded,
          onPressed: () async {
            setState(() => sendingStage = true);
            await submitTripEvent(context, queue: widget.queue, tripId: widget.trip.id, stage: next, onSubmitted: load);
            if (mounted) setState(() => sendingStage = false);
          },
        ),
      ]),
      body: RefreshIndicator(onRefresh: load, child: ListView(padding: pagePadding, children: [
        if (loading && detail == null) const LoadingBlock(),
        if (error != null) NoticeCard(
          icon: error!.startsWith('Offline') ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
          title: error!, error: !error!.startsWith('Offline'),
          message: 'Tap to try again.', action: load,
        ),
        if (detail != null) ...[
          // Trip summary
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: p.hero, borderRadius: BorderRadius.circular(radiusHero)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StatusPill(status),
              const SizedBox(height: 16),
              RouteLine(route: currentTrip.route, onDark: true, large: true),
              const SizedBox(height: 16),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: InfoLine(icon: Icons.local_shipping_outlined, text: widget.trip.vehicle.isEmpty ? 'Vehicle pending' : widget.trip.vehicle, color: p.heroMuted)),
                const SizedBox(width: 8),
                Expanded(child: InfoLine(icon: Icons.event_outlined, text: widget.trip.date, color: p.heroMuted)),
              ]),
            ]),
          ),

          // Live location
          if (currentTrip.active) AppCard(
            color: sharing ? p.goodBg : null,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                IconBadge(sharing ? Icons.my_location_rounded : Icons.location_searching_rounded, tone: sharing ? Tone.good : null, accent: !sharing),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(sharing ? 'Sharing live location' : 'Live location is off', style: context.text.titleMedium?.copyWith(color: sharing ? p.good : null)),
                  Text(sharing ? 'Arrivals are recorded automatically.' : 'Share to send location and open Google Maps.', style: context.text.bodySmall),
                ])),
                Switch(value: sharing, onChanged: (_) => tracking()),
              ]),
              if (sharing && widget.tracker.clock.since != null) Padding(
                padding: const EdgeInsets.only(top: 12),
                child: InfoLine(icon: Icons.timer_outlined, text: 'Driving ${_drivingTime()} since last break', color: p.ink, bold: true),
              ),
              if (widget.tracker.message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.tracker.message!, style: context.text.bodySmall)),
            ]),
          ),

          // Quick actions
          ActionGrid(children: [
            ActionTile(icon: Icons.navigation_outlined, label: 'Directions', accent: true, onTap: () async {
              try { await openDirections(_stop('destination')); } catch (e) { if (context.mounted) showMessage(context, explain(e)); }
            }),
            ActionTile(icon: Icons.folder_open_rounded, label: 'Documents', caption: 'Offline', onTap: () => push(context, TripDocumentsScreen(tripId: widget.trip.id, detail: detail!, cache: documentsCache))),
            ActionTile(icon: Icons.receipt_long_rounded, label: 'Expenses', caption: currentTrip.active ? 'Add claim' : 'View', onTap: () => push(context, ExpenseScreen(tripId: widget.trip.id, api: widget.api, queue: widget.queue, active: currentTrip.active))),
            if (status == 'Planned' || status == 'Dispatched') ActionTile(
              icon: Icons.fact_check_rounded, label: 'Vehicle check', caption: checks.isEmpty ? 'Before departure' : 'Done',
              tone: checks.isEmpty ? null : Tone.good,
              onTap: () => openAndReload(PretripScreen(tripId: widget.trip.id, queue: widget.queue)),
            ),
            if (!closed) ActionTile(icon: Icons.report_problem_rounded, label: 'Report issue', tone: Tone.warn, onTap: () => openAndReload(IssueScreen(tripId: widget.trip.id, queue: widget.queue))),
            if (currentTrip.active || status == 'On Hold') ActionTile(icon: Icons.sos_rounded, label: 'Emergency', tone: Tone.danger, onTap: () => openAndReload(SosScreen(tripId: widget.trip.id, queue: widget.queue, officePhone: officePhone))),
          ]),
          if (checks.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8, left: 4), child: Text('Latest vehicle check: ${checks.last['note']}', style: context.text.bodySmall)),
          const SizedBox(height: 12),

          TripProgressCard(tripId: widget.trip.id, events: events, queue: widget.queue),
          TripContactsCard(
            origin: _stop('origin'), destination: _stop('destination'),
            office: detail!['officeContact'] is Map ? Map<String, dynamic>.from(detail!['officeContact'] as Map) : null,
            consigneeName: lrs.isEmpty ? null : lrs.first.consignee,
            consigneePhone: lrs.isEmpty ? null : lrs.first.consigneePhone,
          ),

          if (issues.isNotEmpty) ...[
            SectionTitle('Reported issues', caption: '${issues.length} on this trip'),
            GroupCard(children: [
              for (final event in issues) ListRow(icon: Icons.report_problem_outlined, tone: Tone.warn, title: humanize('${event['issueType']}'), subtitle: '${event['note'] ?? ''}'),
            ]),
          ],

          SectionTitle('Consignments', caption: '${lrs.length} attached to this trip'),
          if (lrs.isEmpty) const EmptyState(icon: Icons.inventory_2_outlined, title: 'No consignments yet'),
          for (final lr in lrs) _ConsignmentCard(
            lr: lr, canSubmit: currentTrip.active,
            queued: widget.queue.pending.any((item) => item.path == '/driver/trips/${widget.trip.id}/pods' && item.body['lrId'] == lr.id),
            onSubmit: () => openAndReload(PodScreen(tripId: widget.trip.id, lr: lr, queue: widget.queue)),
          ),
        ],
      ])),
    );
  }
}

class _ConsignmentCard extends StatelessWidget {
  const _ConsignmentCard({required this.lr, required this.canSubmit, required this.queued, required this.onSubmit});
  final DriverLr lr;
  final bool canSubmit, queued;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [
      const IconBadge(Icons.inventory_2_outlined),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(lr.number, style: context.text.titleMedium),
        Text(lr.consignee.isEmpty ? 'Consignee unavailable' : lr.consignee, style: context.text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
      ])),
      if (lr.podStatus != null) StatusPill('POD ${lr.podStatus}') else if (queued) const StatusPill('POD waiting to sync', tone: Tone.warn),
    ]),
    const SizedBox(height: 14),
    Row(children: [
      Expanded(child: InfoLine(icon: Icons.place_outlined, text: lr.destination.isEmpty ? '—' : lr.destination)),
      Expanded(child: InfoLine(icon: Icons.all_inbox_outlined, text: '${lr.packages} packages')),
    ]),
    if (lr.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(lr.description, style: context.text.bodySmall)),
    if (canSubmit && lr.podStatus == null && !queued) Padding(
      padding: const EdgeInsets.only(top: 14),
      child: FilledButton.icon(onPressed: onSubmit, icon: const Icon(Icons.photo_camera_outlined), label: const Text('Submit POD')),
    ),
  ]));
}

// ─── Proof of delivery ───────────────────────────────────────────────────────

class PodScreen extends StatefulWidget {
  const PodScreen({super.key, required this.tripId, required this.lr, required this.queue});
  final int tripId;
  final DriverLr lr;
  final OfflineQueue queue;
  @override
  State<PodScreen> createState() => _PodScreenState();
}

class _PodScreenState extends State<PodScreen> {
  final form = GlobalKey<FormState>();
  final receiver = TextEditingController();
  final delivered = TextEditingController();
  final damaged = TextEditingController(text: '0');
  final remarks = TextEditingController();
  String? photoPath;
  final signature = SignatureController(penStrokeWidth: 3, penColor: const Color(0xFF0E1A2B), exportBackgroundColor: Colors.white);
  bool busy = false;

  @override
  void initState() { super.initState(); delivered.text = '${widget.lr.packages}'; }
  @override
  void dispose() { receiver.dispose(); delivered.dispose(); damaged.dispose(); remarks.dispose(); signature.dispose(); super.dispose(); }

  Future<void> takePhoto() async {
    try {
      final path = await takeDriverPhoto('pod');
      if (path != null && mounted) setState(() => photoPath = path);
    } catch (error) { if (mounted) showMessage(context, explain(error)); }
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final count = int.parse(delivered.text);
    final damage = int.parse(damaged.text);
    if (count + damage > widget.lr.packages) { showMessage(context, 'Package counts exceed LR total'); return; }
    if (signature.isEmpty) { showMessage(context, 'Ask receiver to sign'); return; }
    setState(() => busy = true);
    String? signaturePath;
    try {
      final bytes = await signature.toPngBytes();
      if (bytes == null || bytes.length > 650000) throw const ApiFailure('Signature too large; clear and sign again', 0);
      final dir = await getApplicationDocumentsDirectory();
      signaturePath = '${dir.path}/signature-${DateTime.now().microsecondsSinceEpoch}.png';
      await File(signaturePath).writeAsBytes(bytes);
      final sent = await widget.queue.submit('/driver/trips/${widget.tripId}/pods', {
        'lrId': widget.lr.id, 'receiverName': receiver.text.trim(),
        'deliveredPackages': count, 'damagedPackages': damage,
        'remarks': remarks.text.trim(),
        'occurredAt': DateTime.now().toUtc().toIso8601String(),
      }, photoPath: photoPath, signaturePath: signaturePath);
      if (mounted) { showMessage(context, sent ? 'POD sent for office verification' : 'POD saved; sends when online'); Navigator.pop(context); }
    } catch (e) {
      if (signaturePath != null) { try { await File(signaturePath).delete(); } catch (_) {} }
      if (mounted) showMessage(context, explain(e));
    }
    if (mounted) setState(() => busy = false);
  }

  String? _count(String? v) => int.tryParse(v ?? '') == null || int.parse(v!) < 0 ? 'Enter valid count' : null;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text('POD · ${widget.lr.number}')),
      bottomNavigationBar: BottomActionBar(children: [
        PrimaryButton(label: 'Submit POD', busyLabel: 'Sending…', busy: busy, onPressed: submit, icon: Icons.check_rounded),
      ]),
      body: Form(key: form, child: ListView(padding: pagePadding, children: [
        PageIntro(
          eyebrow: 'Proof of delivery',
          title: '${widget.lr.packages} packages',
          message: 'For ${widget.lr.consignee.isEmpty ? 'consignee' : widget.lr.consignee}. Office verifies before closing the LR.',
        ),
        FormSection(title: 'Receiver', children: [
          TextFormField(controller: receiver, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Receiver name', prefixIcon: Icon(Icons.person_outline_rounded)), validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
        ]),
        FormSection(title: 'Packages', caption: 'Delivered plus damaged cannot exceed ${widget.lr.packages}.', children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: TextFormField(controller: delivered, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Delivered'), validator: _count)),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: damaged, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Damaged'), validator: _count)),
          ]),
          TextFormField(controller: remarks, maxLines: 2, decoration: const InputDecoration(labelText: 'Remarks (optional)', alignLabelWithHint: true)),
        ]),
        FormSection(title: 'Photo', children: [
          PhotoTile(label: 'Take POD photo', attached: photoPath != null, onTap: takePhoto),
        ]),
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('Receiver signature', style: context.text.titleMedium)),
            TextButton.icon(onPressed: signature.clear, icon: const Icon(Icons.refresh_rounded, size: 18), label: const Text('Clear')),
          ]),
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: p.muted.withValues(alpha: 0.4), width: 1.4), borderRadius: BorderRadius.circular(radiusControl)),
            child: ClipRRect(borderRadius: BorderRadius.circular(radiusControl - 1), child: Stack(children: [
              Signature(controller: signature, height: 190, backgroundColor: Colors.white),
              Positioned(left: 16, right: 16, bottom: 36, child: IgnorePointer(child: Container(height: 1, color: const Color(0x220E1A2B)))),
              const Positioned(left: 16, bottom: 14, child: IgnorePointer(child: Text('Sign above the line', style: TextStyle(fontSize: 12, color: Color(0xFF8A93A0))))),
            ])),
          ),
        ])),
      ])),
    );
  }
}

// ─── Expenses ────────────────────────────────────────────────────────────────

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key, required this.tripId, required this.api, required this.queue, required this.active});
  final int tripId;
  final DriverApi api;
  final OfflineQueue queue;
  final bool active;
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  static const categories = ['food', 'fuel', 'toll', 'parking', 'loading_unloading', 'weighment', 'repair', 'bhatta', 'challan', 'other'];
  static const paymentModes = ['cash', 'upi', 'bank_transfer', 'fuel_card'];
  String categoryLabel(String value) => switch (value) {
    'fuel' => 'Fuel',
    'loading_unloading' => 'Loading / unloading',
    _ => humanize(value),
  };
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final remarks = TextEditingController();
  final odometer = TextEditingController();
  String category = 'food';
  String paymentMode = 'cash';
  List<Map<String, dynamic>> expenses = [];
  String? photoPath;
  String? error;
  bool busy = false;
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { amount.dispose(); remarks.dispose(); odometer.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      expenses = (await widget.api.get('/driver/trips/${widget.tripId}/expenses') as List)
          .map((item) => Map<String, dynamic>.from(item as Map)).toList();
      error = null;
    } catch (e) { error = explain(e); }
    if (mounted) setState(() => loading = false);
  }

  Future<void> takeReceipt() async {
    try {
      final path = await takeDriverPhoto('receipt');
      if (path != null && mounted) setState(() => photoPath = path);
    } catch (error) { if (mounted) showMessage(context, explain(error)); }
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    if (category == 'fuel' && photoPath == null) { showMessage(context, 'Add fuel receipt photo'); return; }
    setState(() => busy = true);
    try {
      final sent = await widget.queue.submit('/driver/trips/${widget.tripId}/expenses', {
        'category': category, 'amount': double.parse(amount.text),
        // shortcut: odometer travels inside remarks because driver_ledger has no odometer column; add one if office needs mileage reports.
        'paymentMode': paymentMode, 'remarks': category == 'fuel' ? 'Odometer ${odometer.text.trim()} km · ${remarks.text.trim()}' : remarks.text.trim(),
        'occurredAt': DateTime.now().toUtc().toIso8601String(),
      }, photoPath: photoPath);
      amount.clear(); remarks.clear(); odometer.clear();
      photoPath = null;
      if (mounted) showMessage(context, sent ? 'Expense sent for approval' : 'Expense saved; sends when online');
      await load();
    } catch (e) { if (mounted) showMessage(context, explain(e)); }
    if (mounted) setState(() => busy = false);
  }

  IconData _icon(String category) => switch (category) {
    'fuel' => Icons.local_gas_station_outlined,
    'food' => Icons.restaurant_outlined,
    'toll' => Icons.toll_outlined,
    'parking' => Icons.local_parking_outlined,
    'repair' => Icons.build_outlined,
    'challan' => Icons.gavel_outlined,
    _ => Icons.receipt_long_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final fuel = category == 'fuel';
    return Scaffold(
      appBar: AppBar(title: const Text('Trip expenses')),
      body: RefreshIndicator(onRefresh: load, child: ListView(padding: pagePadding, children: [
        if (widget.queue.pending.any((item) => item.path == '/driver/trips/${widget.tripId}/expenses'))
          const NoticeCard(icon: Icons.cloud_upload_outlined, title: 'Claims waiting to sync', message: 'Saved on this phone; sends when connection returns.'),
        if (widget.active) Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PageIntro(eyebrow: 'New claim', title: 'Add an expense', message: 'Office reviews claims before settlement.'),
          FormSection(title: 'Category', children: [
            ChoiceWrap<String>(options: {for (final c in categories) c: categoryLabel(c)}, value: category, onChanged: (v) => setState(() => category = v)),
            if (fuel) Text('Fuel claims need a receipt photo, odometer reading and pump details.', style: context.text.bodySmall?.copyWith(color: context.palette.accentInk)),
          ]),
          FormSection(title: 'Amount', children: [
            TextFormField(
              controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
              validator: (v) { final value = double.tryParse(v ?? ''); return value == null || !value.isFinite || value <= 0 || value > 1000000 ? 'Enter amount between ₹0.01 and ₹10,00,000' : null; },
            ),
            Text('Paid by', style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
            ChoiceWrap<String>(options: {for (final m in paymentModes) m: humanize(m)}, value: paymentMode, onChanged: (v) => setState(() => paymentMode = v)),
          ]),
          FormSection(title: 'Details', children: [
            if (fuel) TextFormField(
              controller: odometer, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Odometer reading', suffixText: 'km', prefixIcon: Icon(Icons.speed_rounded)),
              validator: (v) { final km = int.tryParse(v?.trim() ?? ''); return km == null || km <= 0 || km > 9999999 ? 'Enter odometer reading from dashboard' : null; },
            ),
            TextFormField(controller: remarks, maxLength: 220, decoration: InputDecoration(labelText: fuel ? 'Pump / slip details' : 'Details (optional)'), validator: (v) => fuel && (v == null || v.trim().isEmpty) ? 'Add pump or slip details' : null),
            PhotoTile(label: fuel ? 'Take fuel receipt photo' : 'Add receipt photo', required: fuel, attached: photoPath != null, onTap: takeReceipt),
          ]),
          const SizedBox(height: 4),
          PrimaryButton(label: 'Submit claim', busyLabel: 'Sending…', busy: busy, onPressed: submit, icon: Icons.send_rounded),
        ])),
        SectionTitle('Submitted claims', caption: expenses.isEmpty ? null : '${expenses.length} on this trip'),
        if (error != null) NoticeCard(icon: Icons.error_outline_rounded, title: error!, message: 'Tap to try again.', action: load, error: true),
        if (loading) const LoadingBlock(),
        if (!loading && expenses.isEmpty && error == null) const EmptyState(icon: Icons.receipt_long_outlined, title: 'No claims submitted yet'),
        for (final expense in expenses) AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconBadge(_icon('${expense['category']}')),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(categoryLabel('${expense['category']}'), style: context.text.titleMedium),
              Text('${expense['entryDate']}', style: context.text.bodySmall),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(rupees(expense['amount']), style: context.text.titleLarge),
              const SizedBox(height: 4),
              StatusPill('${expense['status']}'),
            ]),
          ]),
          if ('${expense['remarks'] ?? ''}'.trim().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${expense['remarks']}', style: context.text.bodySmall)),
          if (expense['reviewNote'] is String && (expense['reviewNote'] as String).isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text('Office review: ${expense['reviewNote']}', style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w600))),
          if (expense['settlement'] is Map) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Trip settlement: ${(expense['settlement'] as Map)['status']} · ${(expense['settlement'] as Map)['number']}', style: context.text.bodySmall)),
          if (expense['hasReceipt'] == true) const Padding(padding: EdgeInsets.only(top: 10), child: StatusPill('Receipt attached', tone: Tone.neutral)),
        ])),
      ])),
    );
  }
}
