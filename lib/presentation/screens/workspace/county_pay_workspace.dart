import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../config/routes.dart';
import '../../../core/utils/bill_qr_payload.dart';
import '../../../core/utils/platform_utils.dart';

enum _Role { officer, supervisor, cfo }

class CountyPayWorkspace extends StatefulWidget {
  const CountyPayWorkspace({
    required this.initialRoute,
    this.roleName,
    super.key,
  });

  final String initialRoute;
  final String? roleName;

  @override
  State<CountyPayWorkspace> createState() => _CountyPayWorkspaceState();
}

class _CountyPayWorkspaceState extends State<CountyPayWorkspace> {
  late String _route = widget.initialRoute;
  late _Role _role =
      _roleFromName(widget.roleName) ?? _roleFromRoute(widget.initialRoute);

  static const _navy = Color(0xFF142F3B);
  static const _green = Color(0xFF147D64);
  static const _canvas = Color(0xFFF4F7F6);
  static const _muted = Color(0xFF75858B);
  static const _line = Color(0xFFE8EEEB);

  @override
  void didUpdateWidget(covariant CountyPayWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRoute != widget.initialRoute) {
      _route = widget.initialRoute;
      _role =
          _roleFromName(widget.roleName) ?? _roleFromRoute(widget.initialRoute);
    }
  }

  static _Role? _roleFromName(String? value) {
    for (final role in _Role.values) {
      if (role.name == value) return role;
    }
    return null;
  }

  static _Role _roleFromRoute(String route) {
    if (route.startsWith('/cfo/')) return _Role.cfo;
    if (route.startsWith('/supervisor/')) return _Role.supervisor;
    return _Role.officer;
  }

  List<_NavItem> get _items => switch (_role) {
    _Role.officer => const [
      _NavItem(
        'Overview',
        AppRoutes.officerDashboard,
        Icons.space_dashboard_outlined,
      ),
      _NavItem(
        'Collections',
        AppRoutes.transactionHistory,
        Icons.receipt_long_outlined,
      ),
      _NavItem('Services', AppRoutes.manageServices, Icons.grid_view_rounded),
      _NavItem('Profile', AppRoutes.profile, Icons.person_outline_rounded),
      _NavItem('Settings', AppRoutes.settings, Icons.settings_outlined),
    ],
    _Role.supervisor => const [
      _NavItem(
        'Overview',
        AppRoutes.supervisorDashboard,
        Icons.space_dashboard_outlined,
      ),
      _NavItem(
        'Ward performance',
        AppRoutes.wardPerformance,
        Icons.location_city_outlined,
      ),
      _NavItem('Disputes', AppRoutes.disputes, Icons.flag_outlined, badge: '6'),
      _NavItem(
        'Collections',
        AppRoutes.transactionHistory,
        Icons.receipt_long_outlined,
      ),
      _NavItem('Reports', AppRoutes.reports, Icons.description_outlined),
      _NavItem('Profile', AppRoutes.profile, Icons.person_outline_rounded),
    ],
    _Role.cfo => const [
      _NavItem(
        'Overview',
        AppRoutes.cfoDashboard,
        Icons.space_dashboard_outlined,
      ),
      _NavItem('Analytics', AppRoutes.analytics, Icons.insights_outlined),
      _NavItem('Reports', AppRoutes.reports, Icons.description_outlined),
      _NavItem(
        'Revenue services',
        AppRoutes.manageServices,
        Icons.grid_view_rounded,
      ),
      _NavItem('Officers', AppRoutes.manageOfficers, Icons.groups_outlined),
      _NavItem('Profile', AppRoutes.profile, Icons.person_outline_rounded),
      _NavItem('Settings', AppRoutes.settings, Icons.settings_outlined),
    ],
  };

  _NavItem get _selectedItem {
    for (final item in _items) {
      if (item.route == _route) return item;
    }
    return _NavItem(_titleForRoute(_route), _route, Icons.dashboard_outlined);
  }

  void _navigate(String route, {String? roleName}) {
    final nextRole = _roleFromName(roleName) ?? _role;
    setState(() {
      _route = route;
      _role = nextRole;
    });
    Navigator.of(context).pushReplacementNamed(route, arguments: nextRole.name);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _selectedItem;
    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1120;
            final compact = constraints.maxWidth >= 760 && !wide;
            return Row(
              children: [
                if (wide) _buildSidebar(),
                if (compact) _buildRail(),
                Expanded(
                  child: Column(
                    children: [
                      _buildTopBar(item, wide: wide),
                      Expanded(
                        child: _WorkspacePage(
                          route: _route,
                          role: _role,
                          onNavigate: _navigate,
                          onMessage: _showMessage,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 760
          ? _buildBottomNavigation()
          : null,
    );
  }

  Widget _buildSidebar() {
    final grouped = _items;
    return Container(
      width: 250,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 18, 24),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _navy,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 11),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CountyPay',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'REVENUE PLATFORM',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 9,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _countyPicker(),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Text(
              _role == _Role.cfo
                  ? 'FINANCE'
                  : _role == _Role.supervisor
                  ? 'FIELD OPERATIONS'
                  : 'COLLECTIONS',
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                letterSpacing: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final nav in grouped) _sidebarItem(nav),
                const SizedBox(height: 12),
                _sidebarItem(
                  const _NavItem(
                    'QR bill scan',
                    AppRoutes.qrScanner,
                    Icons.qr_code_scanner_rounded,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F7F5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: _green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All systems operational',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Demo workspace · Sample data',
                          style: TextStyle(color: _muted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: _line),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFE2F1EB),
                  child: Text(
                    'JW',
                    style: TextStyle(
                      color: _green,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jane Wanjiku',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Revenue officer',
                        style: TextStyle(color: _muted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Account menu',
                  icon: const Icon(Icons.more_horiz, color: _muted),
                  onSelected: (route) => _navigate(route),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: AppRoutes.profile,
                      child: Text('Profile'),
                    ),
                    PopupMenuItem(
                      value: AppRoutes.settings,
                      child: Text('Settings'),
                    ),
                    PopupMenuItem(
                      value: AppRoutes.about,
                      child: Text('About CountyPay'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _countyPicker() {
    return PopupMenuButton<_Role>(
      tooltip: 'Switch workspace role',
      onSelected: (role) => _navigate(_homeForRole(role), roleName: role.name),
      itemBuilder: (context) => const [
        PopupMenuItem(value: _Role.officer, child: Text('Revenue officer')),
        PopupMenuItem(value: _Role.supervisor, child: Text('Supervisor')),
        PopupMenuItem(value: _Role.cfo, child: Text('County finance lead')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F8F7),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_city_outlined, color: _green, size: 18),
            const SizedBox(width: 9),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nairobi City County',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Switch workspace role',
                    style: TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(Icons.unfold_more_rounded, color: _muted, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _sidebarItem(_NavItem item) {
    final selected =
        _route == item.route ||
        (_route == AppRoutes.cfoDashboard &&
            item.route == AppRoutes.cfoDashboard) ||
        (_route == AppRoutes.supervisorDashboard &&
            item.route == AppRoutes.supervisorDashboard);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? const Color(0xFFE8F4EF) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _navigate(item.route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(item.icon, size: 19, color: selected ? _green : _muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: selected ? _navy : const Color(0xFF53646B),
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (item.badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBE6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.badge!,
                      style: const TextStyle(
                        color: Color(0xFFB7513B),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRail() {
    final selected = _items
        .indexWhere((item) => item.route == _route)
        .clamp(0, _items.length - 1);
    return Container(
      width: 78,
      color: Colors.white,
      child: NavigationRail(
        backgroundColor: Colors.white,
        selectedIndex: selected,
        onDestinationSelected: (index) => _navigate(_items[index].route),
        labelType: NavigationRailLabelType.all,
        destinations: [
          for (final item in _items)
            NavigationRailDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.icon),
              label: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final items = _items.take(4).toList();
    var selected = items.indexWhere((item) => item.route == _route);
    if (selected < 0) selected = 0;
    return NavigationBar(
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFDDF0E8),
      selectedIndex: selected,
      onDestinationSelected: (index) => _navigate(items[index].route),
      destinations: [
        for (final item in items)
          NavigationDestination(icon: Icon(item.icon), label: item.label),
      ],
    );
  }

  Widget _buildTopBar(_NavItem item, {required bool wide}) {
    return Container(
      height: 76,
      padding: EdgeInsets.symmetric(horizontal: wide ? 30 : 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          if (!wide) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _navy,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.account_balance_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Nairobi City County  /  ${_role.label}',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          if (wide)
            SizedBox(
              width: 255,
              height: 39,
              child: TextField(
                onSubmitted: (_) => _showMessage(
                  'Search is ready when live data is connected.',
                ),
                decoration: InputDecoration(
                  hintText: 'Search anything…',
                  hintStyle: const TextStyle(color: _muted, fontSize: 11),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  filled: true,
                  fillColor: const Color(0xFFF5F8F7),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => _showMessage('You’re all caught up.'),
            icon: Badge(
              smallSize: 7,
              backgroundColor: const Color(0xFFEA7C56),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: _navy,
                size: 21,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account',
            onSelected: (route) => route == 'logout'
                ? _navigate(AppRoutes.login)
                : _navigate(route),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: AppRoutes.profile,
                child: Text('My profile'),
              ),
              PopupMenuItem(value: AppRoutes.settings, child: Text('Settings')),
              PopupMenuItem(
                value: AppRoutes.about,
                child: Text('About CountyPay'),
              ),
              PopupMenuDivider(),
              PopupMenuItem(value: 'logout', child: Text('Sign out')),
            ],
            child: const Padding(
              padding: EdgeInsets.only(left: 8),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFFE2F1EB),
                child: Text(
                  'JW',
                  style: TextStyle(
                    color: _green,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          if (!wide && MediaQuery.sizeOf(context).width < 760)
            PopupMenuButton<String>(
              tooltip: 'More pages',
              onSelected: _navigate,
              itemBuilder: (context) => [
                for (final nav in _items.skip(4))
                  PopupMenuItem(value: nav.route, child: Text(nav.label)),
                const PopupMenuItem(
                  value: AppRoutes.qrScanner,
                  child: Text('QR bill scan'),
                ),
              ],
              icon: const Icon(Icons.more_vert_rounded, color: _navy),
            ),
          const SizedBox(width: 6),
          if (_role == _Role.officer)
            FilledButton.icon(
              onPressed: () => _navigate(AppRoutes.newPayment),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New collection'),
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _homeForRole(_Role role) => switch (role) {
    _Role.officer => AppRoutes.officerDashboard,
    _Role.supervisor => AppRoutes.supervisorDashboard,
    _Role.cfo => AppRoutes.cfoDashboard,
  };

  String _titleForRoute(String route) => switch (route) {
    AppRoutes.newPayment => 'New collection',
    AppRoutes.paymentMethod => 'Payment method',
    AppRoutes.transactionHistory => 'Collections',
    AppRoutes.receiptPreview => 'Receipt preview',
    AppRoutes.qrScanner => 'Bill QR scan',
    AppRoutes.wardPerformance => 'Ward performance',
    AppRoutes.disputes => 'Disputes',
    AppRoutes.analytics => 'Analytics',
    AppRoutes.reports => 'Reports',
    AppRoutes.manageServices => 'Revenue services',
    AppRoutes.manageOfficers => 'Officers',
    AppRoutes.profile => 'My profile',
    AppRoutes.settings => 'Settings',
    AppRoutes.about => 'About CountyPay',
    _ => 'Overview',
  };
}

class _NavItem {
  const _NavItem(this.label, this.route, this.icon, {this.badge});

  final String label;
  final String route;
  final IconData icon;
  final String? badge;
}

extension on _Role {
  String get label => switch (this) {
    _Role.officer => 'Revenue officer',
    _Role.supervisor => 'Supervisor',
    _Role.cfo => 'Finance lead',
  };
}

class _WorkspacePage extends StatelessWidget {
  const _WorkspacePage({
    required this.route,
    required this.role,
    required this.onNavigate,
    required this.onMessage,
  });

  final String route;
  final _Role role;
  final ValueChanged<String> onNavigate;
  final ValueChanged<String> onMessage;

  @override
  Widget build(BuildContext context) {
    return _WorkspacePageBody(
      route: route,
      role: role,
      onNavigate: onNavigate,
      onMessage: onMessage,
    );
  }
}

class _WorkspacePageBody extends StatefulWidget {
  const _WorkspacePageBody({
    required this.route,
    required this.role,
    required this.onNavigate,
    required this.onMessage,
  });

  final String route;
  final _Role role;
  final ValueChanged<String> onNavigate;
  final ValueChanged<String> onMessage;

  @override
  State<_WorkspacePageBody> createState() => _WorkspacePageBodyState();
}

class _WorkspacePageBodyState extends State<_WorkspacePageBody> {
  static const _ink = Color(0xFF142F3B);
  static const _green = Color(0xFF147D64);
  static const _muted = Color(0xFF75858B);
  static const _line = Color(0xFFE8EEEB);
  static const _sampleTransactions = <_TransactionRow>[
    _TransactionRow(
      'CP-2084',
      'Business permit',
      'Amina Wanjiku',
      'KES 8,500',
      'M-Pesa',
      '08:42',
      'Paid',
    ),
    _TransactionRow(
      'CP-2083',
      'Market stall rent',
      'Peter Otieno',
      'KES 2,400',
      'Cash',
      '08:28',
      'Paid',
    ),
    _TransactionRow(
      'CP-2082',
      'Parking fee',
      'James Mwangi',
      'KES 400',
      'M-Pesa',
      '08:17',
      'Pending',
    ),
    _TransactionRow(
      'CP-2081',
      'Land rates',
      'Grace Njeri',
      'KES 14,200',
      'M-Pesa',
      '07:56',
      'Paid',
    ),
  ];

  final _currency = NumberFormat.currency(
    locale: 'en_KE',
    symbol: 'KES ',
    decimalDigits: 0,
  );
  final _amount = TextEditingController();
  final _phone = TextEditingController();
  final _payer = TextEditingController();
  final _account = TextEditingController();
  String _service = 'Single business permit';
  String _method = 'M-Pesa';
  String _filter = 'All';
  String _period = 'This week';
  String _query = '';
  String? _scannedBill;
  bool _emailReceipts = true;
  bool _syncOnWifi = false;
  bool _compactMode = false;

  @override
  void dispose() {
    _amount.dispose();
    _phone.dispose();
    _payer.dispose();
    _account.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;
    final body = switch (widget.route) {
      AppRoutes.officerDashboard ||
      AppRoutes.supervisorDashboard ||
      AppRoutes.cfoDashboard => _overview(),
      AppRoutes.newPayment => _newPayment(),
      AppRoutes.paymentMethod => _paymentMethodPage(),
      AppRoutes.transactionHistory => _collections(),
      AppRoutes.receiptPreview => _receipt(),
      AppRoutes.qrScanner => _qrScanner(),
      AppRoutes.wardPerformance => _wardPerformance(),
      AppRoutes.disputes => _disputes(),
      AppRoutes.analytics => _analytics(),
      AppRoutes.reports => _reports(),
      AppRoutes.manageServices => _services(),
      AppRoutes.manageOfficers => _officers(),
      AppRoutes.profile => _profile(),
      AppRoutes.settings => _settings(),
      AppRoutes.about => _about(),
      _ => _overview(),
    };

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 30,
        26,
        compact ? 16 : 30,
        36,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1460),
          child: body,
        ),
      ),
    );
  }

  Widget _overview() {
    final cfo = widget.role == _Role.cfo;
    final supervisor = widget.role == _Role.supervisor;
    final title = cfo
        ? 'Revenue at a glance'
        : supervisor
        ? 'Your wards, at a glance'
        : 'Good morning, Jane';
    final subtitle = cfo
        ? 'County-wide collection performance and finance operations.'
        : supervisor
        ? 'Today’s collection activity across your assigned wards.'
        : 'Here’s your collection activity for today.';
    final metrics = cfo
        ? const [
            _MetricData(
              'Revenue this month',
              'KES 24.8M',
              '+12.6%',
              Icons.account_balance_wallet_outlined,
              Color(0xFFE5F3EC),
              Color(0xFF147D64),
            ),
            _MetricData(
              'Successful collections',
              '8,492',
              '+8.2%',
              Icons.check_circle_outline_rounded,
              Color(0xFFEAF0FE),
              Color(0xFF496BC0),
            ),
            _MetricData(
              'Active revenue streams',
              '36',
              'Across 17 wards',
              Icons.grid_view_rounded,
              Color(0xFFFFF3E5),
              Color(0xFFB87824),
            ),
            _MetricData(
              'Needs attention',
              '18',
              '12 disputes · 6 sync',
              Icons.error_outline_rounded,
              Color(0xFFFFEDEA),
              Color(0xFFBB604A),
            ),
          ]
        : supervisor
        ? const [
            _MetricData(
              'Today’s collections',
              'KES 482,500',
              '+9.4%',
              Icons.payments_outlined,
              Color(0xFFE5F3EC),
              Color(0xFF147D64),
            ),
            _MetricData(
              'Transactions',
              '184',
              '+16 today',
              Icons.receipt_long_outlined,
              Color(0xFFEAF0FE),
              Color(0xFF496BC0),
            ),
            _MetricData(
              'Wards monitored',
              '8',
              'All reporting',
              Icons.location_city_outlined,
              Color(0xFFFFF3E5),
              Color(0xFFB87824),
            ),
            _MetricData(
              'Open disputes',
              '6',
              '2 need review',
              Icons.flag_outlined,
              Color(0xFFFFEDEA),
              Color(0xFFBB604A),
            ),
          ]
        : const [
            _MetricData(
              'Collected today',
              'KES 48,250',
              '+12.8%',
              Icons.payments_outlined,
              Color(0xFFE5F3EC),
              Color(0xFF147D64),
            ),
            _MetricData(
              'Payments recorded',
              '26',
              '+4 vs yesterday',
              Icons.receipt_long_outlined,
              Color(0xFFEAF0FE),
              Color(0xFF496BC0),
            ),
            _MetricData(
              'Sync queue',
              '3',
              'Saved on device',
              Icons.cloud_upload_outlined,
              Color(0xFFFFF3E5),
              Color(0xFFB87824),
            ),
            _MetricData(
              'Collection target',
              '76%',
              'KES 15,750 to go',
              Icons.flag_outlined,
              Color(0xFFF1EAFE),
              Color(0xFF795AB8),
            ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: DateFormat(
            'EEEE, d MMMM',
          ).format(DateTime.now()).toUpperCase(),
          title: title,
          subtitle: subtitle,
          trailing: Wrap(
            spacing: 9,
            children: [
              OutlinedButton.icon(
                onPressed: () => widget.onNavigate(AppRoutes.reports),
                icon: const Icon(Icons.file_download_outlined, size: 17),
                label: const Text('Export'),
              ),
              if (!cfo && !supervisor)
                FilledButton.icon(
                  onPressed: () => widget.onNavigate(AppRoutes.newPayment),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New collection'),
                  style: FilledButton.styleFrom(backgroundColor: _green),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth > 1050
                ? 4
                : constraints.maxWidth > 690
                ? 2
                : 1;
            final width = (constraints.maxWidth - ((count - 1) * 14)) / count;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width: width,
                    child: _StatCard(data: metric),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final chart = _Panel(
              title: cfo ? 'Monthly revenue' : 'Collection trend',
              subtitle: cfo
                  ? 'County total · KES'
                  : 'Revenue collected over the last seven days',
              action: _periodPicker(),
              child: const _RevenueChart(),
            );
            final breakdown = _Panel(
              title: cfo ? 'Collection channels' : 'Revenue by service',
              subtitle: cfo
                  ? 'Payment mix this month'
                  : 'Today’s top earning services',
              child: _breakdown(cfo: cfo),
            );
            if (constraints.maxWidth < 900) {
              return Column(
                children: [chart, const SizedBox(height: 16), breakdown],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: chart),
                const SizedBox(width: 16),
                Expanded(flex: 4, child: breakdown),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        _Panel(
          title: supervisor ? 'Latest ward collections' : 'Recent collections',
          subtitle: 'Latest activity · Sample data',
          action: TextButton(
            onPressed: () => widget.onNavigate(AppRoutes.transactionHistory),
            child: const Text('View all'),
          ),
          child: _transactionList(_sampleTransactions.take(4).toList()),
        ),
      ],
    );
  }

  Widget _periodPicker() {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: _period,
        borderRadius: BorderRadius.circular(12),
        items: const ['This week', 'This month', 'This year']
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (value) => setState(() => _period = value ?? 'This week'),
      ),
    );
  }

  Widget _breakdown({required bool cfo}) {
    final entries = cfo
        ? const [
            ('M-Pesa', 'KES 17.2M', 0.69, Color(0xFF147D64)),
            ('Bank', 'KES 4.6M', 0.19, Color(0xFF5579C5)),
            ('Cash', 'KES 3.0M', 0.12, Color(0xFFD08A35)),
          ]
        : const [
            ('Business permits', 'KES 18,200', 0.82, Color(0xFF147D64)),
            ('Market rent', 'KES 6,400', 0.58, Color(0xFF5579C5)),
            ('Parking fees', 'KES 3,250', 0.36, Color(0xFFD08A35)),
          ];
    return Column(
      children: [
        for (final entry in entries) ...[
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: entry.$4,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  entry.$1,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                entry.$2,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: entry.$3,
              minHeight: 6,
              color: entry.$4,
              backgroundColor: const Color(0xFFF0F3F2),
            ),
          ),
          const SizedBox(height: 17),
        ],
        const SizedBox(height: 3),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => widget.onNavigate(
              cfo ? AppRoutes.analytics : AppRoutes.manageServices,
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 16),
            label: Text(cfo ? 'Open analytics' : 'All services'),
          ),
        ),
      ],
    );
  }

  Widget _collections() {
    final visible = _sampleTransactions.where((transaction) {
      final matchesFilter = _filter == 'All' || transaction.status == _filter;
      final matchesQuery =
          _query.isEmpty ||
          transaction.payer.toLowerCase().contains(_query.toLowerCase()) ||
          transaction.reference.toLowerCase().contains(_query.toLowerCase()) ||
          transaction.service.toLowerCase().contains(_query.toLowerCase());
      return matchesFilter && matchesQuery;
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'FIELD ACTIVITY',
          title: 'Collections',
          subtitle:
              'Track receipts and payment status across recent collections.',
          trailing: FilledButton.icon(
            onPressed: () => widget.onNavigate(AppRoutes.newPayment),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('New collection'),
            style: FilledButton.styleFrom(backgroundColor: _green),
          ),
        ),
        const SizedBox(height: 22),
        _Panel(
          title: 'All transactions',
          subtitle: 'Your most recent activity · Demo records',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (value) => setState(() => _query = value),
                      decoration: const InputDecoration(
                        hintText: 'Search by receipt, payer, or service',
                        prefixIcon: Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  PopupMenuButton<String>(
                    initialValue: _filter,
                    onSelected: (value) => setState(() => _filter = value),
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'All', child: Text('All statuses')),
                      PopupMenuItem(value: 'Paid', child: Text('Paid')),
                      PopupMenuItem(value: 'Pending', child: Text('Pending')),
                    ],
                    child: OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: Text(_filter == 'All' ? 'Filter' : _filter),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              if (visible.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Text(
                    'No collections match this search.',
                    style: TextStyle(color: _muted),
                  ),
                )
              else
                _transactionList(visible),
            ],
          ),
        ),
      ],
    );
  }

  Widget _newPayment() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageIntro(
          eyebrow: 'COLLECT REVENUE',
          title: 'New collection',
          subtitle:
              'Record a county payment. Review details before continuing.',
        ),
        const SizedBox(height: 20),
        _previewBanner(
          'Preview mode · Collections are not submitted to the payment service.',
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final content = _Panel(
              title: 'Collection details',
              subtitle: 'Enter the bill and payer information',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => widget.onNavigate(AppRoutes.qrScanner),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: const Text('Scan bill QR'),
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _service,
                    decoration: const InputDecoration(
                      labelText: 'Revenue service',
                      prefixIcon: Icon(Icons.receipt_long_outlined),
                    ),
                    items:
                        const [
                              'Single business permit',
                              'Market stall rent',
                              'Parking fee',
                              'Land rates',
                            ]
                            .map(
                              (service) => DropdownMenuItem(
                                value: service,
                                child: Text(service),
                              ),
                            )
                            .toList(),
                    onChanged: (value) =>
                        setState(() => _service = value ?? _service),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: 'KES  ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _payer,
                    decoration: const InputDecoration(
                      labelText: 'Payer name',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _account,
                    decoration: const InputDecoration(
                      labelText: 'Bill or account reference',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_method == 'M-Pesa')
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Payer phone number',
                        hintText: '07XX XXX XXX',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                  const SizedBox(height: 18),
                  const Text(
                    'Payment method',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: 'M-Pesa',
                        label: Text('M-Pesa'),
                        icon: Icon(Icons.phone_android_rounded),
                      ),
                      ButtonSegment(
                        value: 'Cash',
                        label: Text('Cash'),
                        icon: Icon(Icons.payments_outlined),
                      ),
                    ],
                    selected: {_method},
                    onSelectionChanged: (value) =>
                        setState(() => _method = value.first),
                  ),
                  if (_scannedBill != null) ...[
                    const SizedBox(height: 12),
                    _previewBanner(
                      'Bill details loaded from QR. Review each field before continuing.',
                    ),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _continueCollection,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Review collection'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            );
            if (constraints.maxWidth < 900) return content;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: content),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: _Panel(
                    title: 'Quick guidance',
                    subtitle: 'Keep collections accurate',
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _GuidanceRow(
                          icon: Icons.verified_outlined,
                          text:
                              'Confirm the service and amount against the bill.',
                        ),
                        SizedBox(height: 15),
                        _GuidanceRow(
                          icon: Icons.phone_iphone_rounded,
                          text:
                              'For M-Pesa, check the payer’s number before continuing.',
                        ),
                        SizedBox(height: 15),
                        _GuidanceRow(
                          icon: Icons.cloud_off_outlined,
                          text:
                              'Offline records stay on this device until sync is available.',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  void _continueCollection() {
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) {
      widget.onMessage('Enter an amount greater than zero.');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.fact_check_outlined, color: _green, size: 32),
        title: const Text('Review collection'),
        content: Text(
          '$_service\n${_currency.format(amount)}\n$_method · Preview only',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Edit details'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onNavigate(AppRoutes.paymentMethod);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Widget _paymentMethodPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'PAYMENT',
          title: 'Choose a method',
          subtitle: 'Select how this collection will be recorded.',
        ),
        const SizedBox(height: 20),
        _previewBanner('Preview mode · This screen does not charge a payer.'),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: constraints.maxWidth > 850
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth,
                child: _MethodCard(
                  icon: Icons.phone_android_rounded,
                  iconColor: const Color(0xFF178A5B),
                  title: 'M-Pesa STK Push',
                  description:
                      'Send a secure payment prompt to the payer’s phone.',
                  detail: 'Payer confirms with their M-Pesa PIN',
                  onTap: () => _showPaymentPreview('M-Pesa STK Push'),
                ),
              ),
              SizedBox(
                width: constraints.maxWidth > 850
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth,
                child: _MethodCard(
                  icon: Icons.payments_outlined,
                  iconColor: const Color(0xFF4E73C2),
                  title: 'Cash collection',
                  description:
                      'Record a cash payment received at the service point.',
                  detail: 'Issue a digital receipt immediately',
                  onTap: () => _showPaymentPreview('Cash collection'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Payment security',
          subtitle: 'Clear status, every step of the way',
          child: const _GuidanceRow(
            icon: Icons.shield_outlined,
            text:
                'M-Pesa payments remain pending until the provider confirms the result.',
          ),
        ),
      ],
    );
  }

  void _showPaymentPreview(String method) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_outline_rounded,
          color: _green,
          size: 32,
        ),
        title: const Text('Preview collection recorded'),
        content: Text('$method\nReference CP-2085\nNo payment was sent.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onNavigate(AppRoutes.receiptPreview);
            },
            child: const Text('View receipt'),
          ),
        ],
      ),
    );
  }

  Widget _receipt() {
    const receiptUri =
        'countypay://receipt?v=1&reference=CP-2084&amountMinor=850000';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'DIGITAL RECEIPT',
          title: 'Receipt preview',
          subtitle: 'A clean, shareable record for the payer.',
          trailing: OutlinedButton.icon(
            onPressed: () => widget.onMessage(
              'Receipt export is available when connected to production services.',
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 17),
            label: const Text('Share receipt'),
          ),
        ),
        const SizedBox(height: 20),
        _previewBanner('Sample receipt · This is not proof of a live payment.'),
        const SizedBox(height: 16),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _line),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D142F3B),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F4ED),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: const Icon(
                      Icons.account_balance_rounded,
                      color: _green,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'NAIROBI CITY COUNTY',
                    style: TextStyle(
                      color: _ink,
                      letterSpacing: 1.1,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Official revenue receipt',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'KES 8,500',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 34,
                      letterSpacing: -1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const _StatusTag(label: 'SAMPLE · PAID', positive: true),
                  const SizedBox(height: 22),
                  const Divider(color: _line),
                  const SizedBox(height: 14),
                  const _ReceiptLine(label: 'Receipt number', value: 'CP-2084'),
                  const _ReceiptLine(
                    label: 'Service',
                    value: 'Business permit',
                  ),
                  const _ReceiptLine(label: 'Payer', value: 'Amina Wanjiku'),
                  const _ReceiptLine(
                    label: 'Payment method',
                    value: 'M-Pesa · QHG7K2L9',
                  ),
                  const _ReceiptLine(
                    label: 'Date and time',
                    value: '03 Dec 2026 · 08:42 EAT',
                  ),
                  const SizedBox(height: 18),
                  QrImageView(
                    data: receiptUri,
                    size: 124,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Scan to verify this receipt',
                    style: TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _qrScanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'BILL INTAKE',
          title: 'Scan a bill QR',
          subtitle:
              'Bring bill details into a collection without retyping them.',
        ),
        const SizedBox(height: 20),
        _previewBanner(
          'Scanned details are untrusted until you review them. Scanning never submits a payment.',
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'QR bill reader',
          subtitle:
              'Scan a version 1 CountyPay bill code or paste the link below',
          child: _BillQrReader(
            onScanned: (payload) {
              setState(() => _scannedBill = payload);
              try {
                final bill = BillQrPayload.parse(payload);
                widget.onMessage(
                  'Bill loaded: ${bill.service} · ${_currency.format(bill.amountMinor / 100)}',
                );
              } on FormatException catch (error) {
                widget.onMessage(error.message);
              }
            },
          ),
        ),
        if (_scannedBill != null) ...[
          const SizedBox(height: 16),
          _Panel(
            title: 'Scanned content',
            subtitle: 'Review before moving to the collection form',
            child: SelectableText(
              _scannedBill!,
              style: const TextStyle(color: _ink, fontSize: 12),
            ),
          ),
        ],
        const SizedBox(height: 14),
        TextButton.icon(
          onPressed: () => widget.onNavigate(AppRoutes.newPayment),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Back to collection form'),
        ),
      ],
    );
  }

  Widget _wardPerformance() {
    const wards = [
      ('Westlands', 'KES 186,400', 0.92, '+14.2%', true),
      ('Kilimani', 'KES 142,850', 0.78, '+8.7%', true),
      ('Embakasi Central', 'KES 116,200', 0.64, '+3.1%', true),
      ('Dagoretti North', 'KES 98,700', 0.55, '−2.4%', false),
      ('Lang’ata', 'KES 74,350', 0.43, '+5.8%', true),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'SUPERVISOR VIEW',
          title: 'Ward performance',
          subtitle:
              'Compare collections, targets, and daily movement across wards.',
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children:
              const [
                    _MetricData(
                      'Total today',
                      'KES 618,500',
                      '+9.4%',
                      Icons.payments_outlined,
                      Color(0xFFE5F3EC),
                      _green,
                    ),
                    _MetricData(
                      'Wards on target',
                      '6 of 8',
                      '75% of wards',
                      Icons.track_changes_outlined,
                      Color(0xFFEAF0FE),
                      Color(0xFF496BC0),
                    ),
                    _MetricData(
                      'Active officers',
                      '42',
                      'Across 8 wards',
                      Icons.groups_outlined,
                      Color(0xFFFFF3E5),
                      Color(0xFFB87824),
                    ),
                  ]
                  .map(
                    (metric) =>
                        SizedBox(width: 265, child: _StatCard(data: metric)),
                  )
                  .toList(),
        ),
        const SizedBox(height: 18),
        _Panel(
          title: 'Collection by ward',
          subtitle: 'Compared with daily target · Sample data',
          child: Column(
            children: [
              for (final ward in wards)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          ward.$1,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ward.$3,
                            minHeight: 9,
                            backgroundColor: const Color(0xFFF0F3F2),
                            color: ward.$3 > .7
                                ? _green
                                : const Color(0xFFD08A35),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      SizedBox(
                        width: 110,
                        child: Text(
                          ward.$2,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      SizedBox(
                        width: 58,
                        child: Text(
                          ward.$4,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: ward.$5 ? _green : const Color(0xFFB7513B),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Needs attention',
          subtitle: 'Follow up with teams below target',
          child: const _GuidanceRow(
            icon: Icons.notifications_active_outlined,
            text:
                'Dagoretti North is 12% below its daily target. Check in with the ward team.',
          ),
        ),
      ],
    );
  }

  Widget _disputes() {
    final items = [
      (
        'DP-1042',
        'Duplicate parking charge',
        'Westlands · James M.',
        '12 min ago',
        'Open',
      ),
      (
        'DP-1039',
        'Permit amount mismatch',
        'Kilimani · Anne W.',
        '38 min ago',
        'Review',
      ),
      (
        'DP-1034',
        'Receipt not received',
        'Embakasi · Mark O.',
        '1 hr ago',
        'Review',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'SUPERVISOR QUEUE',
          title: 'Disputes',
          subtitle: 'Review payer concerns and keep a clear resolution trail.',
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children:
              const [
                    _MetricData(
                      'Open',
                      '6',
                      '2 urgent',
                      Icons.flag_outlined,
                      Color(0xFFFFEDEA),
                      Color(0xFFBB604A),
                    ),
                    _MetricData(
                      'In review',
                      '8',
                      'Across 4 wards',
                      Icons.manage_search_rounded,
                      Color(0xFFFFF3E5),
                      Color(0xFFB87824),
                    ),
                    _MetricData(
                      'Resolved today',
                      '14',
                      '+3 vs yesterday',
                      Icons.task_alt_rounded,
                      Color(0xFFE5F3EC),
                      _green,
                    ),
                  ]
                  .map(
                    (metric) =>
                        SizedBox(width: 250, child: _StatCard(data: metric)),
                  )
                  .toList(),
        ),
        const SizedBox(height: 18),
        _Panel(
          title: 'Recent disputes',
          subtitle: 'Sample queue · Select an item to review',
          child: Column(
            children: [
              for (final dispute in items)
                _ActionListTile(
                  icon: Icons.report_gmailerrorred_outlined,
                  title: dispute.$2,
                  subtitle: '${dispute.$1} · ${dispute.$3} · ${dispute.$4}',
                  trailing: _StatusTag(label: dispute.$5, positive: false),
                  onTap: () => _showDisputeDialog(dispute.$1, dispute.$2),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDisputeDialog(String reference, String title) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(
          '$reference\n\nThis sample dispute can be assigned, marked for review, or resolved when connected to the live case service.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onMessage('$reference marked for review.');
            },
            child: const Text('Mark for review'),
          ),
        ],
      ),
    );
  }

  Widget _analytics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'FINANCE INTELLIGENCE',
          title: 'Revenue analytics',
          subtitle:
              'Understand collection trends and identify where to focus next.',
          trailing: _periodPicker(),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children:
              [
                    _MetricData(
                      'Revenue',
                      'KES 24.8M',
                      '+12.6%',
                      Icons.trending_up_rounded,
                      Color(0xFFE5F3EC),
                      _green,
                    ),
                    _MetricData(
                      'Average receipt',
                      'KES 2,920',
                      '+4.2%',
                      Icons.receipt_outlined,
                      Color(0xFFEAF0FE),
                      Color(0xFF496BC0),
                    ),
                    _MetricData(
                      'Digital share',
                      '88%',
                      '+6.1 pts',
                      Icons.phone_android_rounded,
                      Color(0xFFF1EAFE),
                      Color(0xFF795AB8),
                    ),
                    _MetricData(
                      'Collection rate',
                      '76.4%',
                      '+3.7 pts',
                      Icons.track_changes_outlined,
                      Color(0xFFFFF3E5),
                      Color(0xFFB87824),
                    ),
                  ]
                  .map(
                    (metric) =>
                        SizedBox(width: 250, child: _StatCard(data: metric)),
                  )
                  .toList(),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final chart = _Panel(
              title: 'Monthly trend',
              subtitle: 'Revenue vs previous period',
              child: const _RevenueChart(),
            );
            final insight = _Panel(
              title: 'Collection insights',
              subtitle: 'Highlights from sample totals',
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InsightTile(
                    color: Color(0xFF147D64),
                    title: 'Digital payments lead',
                    body:
                        'M-Pesa and bank collections account for 88% of revenue.',
                  ),
                  SizedBox(height: 15),
                  _InsightTile(
                    color: Color(0xFFD08A35),
                    title: 'Market rent is rising',
                    body: 'Collections are up 14% over the previous period.',
                  ),
                  SizedBox(height: 15),
                  _InsightTile(
                    color: Color(0xFF5579C5),
                    title: 'Review low activity wards',
                    body: 'Three wards are below 60% of their weekly target.',
                  ),
                ],
              ),
            );
            if (constraints.maxWidth < 900) {
              return Column(
                children: [chart, const SizedBox(height: 16), insight],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: chart),
                const SizedBox(width: 16),
                Expanded(flex: 4, child: insight),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _reports() {
    final reports = const [
      _ReportData(
        'Daily collection summary',
        'Collections, channels, and outstanding sync items',
        Icons.today_outlined,
        'Updated today',
      ),
      _ReportData(
        'Ward performance',
        'Targets, collections, and officer activity by ward',
        Icons.location_city_outlined,
        'Updated 08:30',
      ),
      _ReportData(
        'Service revenue',
        'Compare revenue streams across a selected period',
        Icons.grid_view_rounded,
        'Updated today',
      ),
      _ReportData(
        'M-Pesa reconciliation',
        'Match provider confirmations with county records',
        Icons.compare_arrows_rounded,
        'Updated yesterday',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'FINANCE OPERATIONS',
          title: 'Reports',
          subtitle: 'Prepare clear revenue reports for review and sharing.',
        ),
        const SizedBox(height: 22),
        _Panel(
          title: 'Report library',
          subtitle: 'Choose a report, then select a date range',
          child: Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final report in reports)
                SizedBox(
                  width: 310,
                  child: _ReportCard(
                    data: report,
                    onTap: () => widget.onMessage(
                      '${report.title} is ready to configure when live reporting is connected.',
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Recent exports',
          subtitle: 'Sample report activity',
          child: Column(
            children: const [
              _ActionListTile(
                icon: Icons.picture_as_pdf_outlined,
                title: 'November revenue summary',
                subtitle: 'PDF · 2 Dec 2026 · Generated by Finance',
                trailing: Icon(Icons.download_outlined, color: _muted),
              ),
              _ActionListTile(
                icon: Icons.table_chart_outlined,
                title: 'Westlands ward collections',
                subtitle: 'CSV · 1 Dec 2026 · Generated by Jane Wanjiku',
                trailing: Icon(Icons.download_outlined, color: _muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  final _servicesList = <_ServiceData>[
    _ServiceData(
      'Single business permit',
      'Business licensing',
      'KES 8,500',
      true,
      '2,184 collections',
    ),
    _ServiceData(
      'Market stall rent',
      'Markets',
      'KES 2,400',
      true,
      '1,386 collections',
    ),
    _ServiceData(
      'Parking fee',
      'Transport',
      'KES 400',
      true,
      '4,720 collections',
    ),
    _ServiceData('Land rates', 'Property', 'Variable', true, '816 collections'),
    _ServiceData(
      'Outdoor advertising',
      'Permits',
      'KES 12,000',
      false,
      'Paused',
    ),
  ];

  Widget _services() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'REVENUE CATALOG',
          title: 'Revenue services',
          subtitle:
              'Keep county services, fees, and availability in one place.',
          trailing: FilledButton.icon(
            onPressed: _showAddServiceDialog,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add service'),
            style: FilledButton.styleFrom(backgroundColor: _green),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children:
              [
                    _MetricData(
                      'Active services',
                      '${_servicesList.where((s) => s.active).length}',
                      'Across 8 categories',
                      Icons.grid_view_rounded,
                      Color(0xFFE5F3EC),
                      _green,
                    ),
                    const _MetricData(
                      'Collected this month',
                      'KES 5.82M',
                      '+11.2%',
                      Icons.payments_outlined,
                      Color(0xFFEAF0FE),
                      Color(0xFF496BC0),
                    ),
                    const _MetricData(
                      'Needs review',
                      '2',
                      'Fee review due',
                      Icons.edit_note_rounded,
                      Color(0xFFFFF3E5),
                      Color(0xFFB87824),
                    ),
                  ]
                  .map(
                    (metric) =>
                        SizedBox(width: 250, child: _StatCard(data: metric)),
                  )
                  .toList(),
        ),
        const SizedBox(height: 18),
        _Panel(
          title: 'Service catalog',
          subtitle: '${_servicesList.length} services configured · Sample data',
          child: Column(
            children: [
              for (var i = 0; i < _servicesList.length; i++)
                _ServiceListTile(
                  service: _servicesList[i],
                  onEdit: () => widget.onMessage(
                    'Service editing will save once the catalog API is connected.',
                  ),
                  onToggle: (active) =>
                      setState(() => _servicesList[i].active = active),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddServiceDialog() {
    final name = TextEditingController();
    final fee = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add a revenue service'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Service name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: fee,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Default fee',
                  prefixText: 'KES ',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              setState(
                () => _servicesList.insert(
                  0,
                  _ServiceData(
                    name.text.trim(),
                    'New category',
                    fee.text.isEmpty ? 'Variable' : 'KES ${fee.text}',
                    true,
                    'No collections yet',
                  ),
                ),
              );
              Navigator.pop(dialogContext);
              widget.onMessage('Service added to this preview.');
            },
            child: const Text('Add service'),
          ),
        ],
      ),
    ).whenComplete(() {
      name.dispose();
      fee.dispose();
    });
  }

  Widget _officers() {
    const officers = [
      ('JW', 'Jane Wanjiku', 'Westlands', 'Today · 08:42', 'Active'),
      ('PO', 'Peter Otieno', 'Kilimani', 'Today · 08:31', 'Active'),
      ('GN', 'Grace Njeri', 'Embakasi Central', 'Today · 08:17', 'Active'),
      ('JM', 'James Mwangi', 'Dagoretti North', 'Yesterday · 17:05', 'Offline'),
      ('AM', 'Anne Muthoni', 'Lang’ata', 'Today · 07:50', 'Active'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'TEAM ADMINISTRATION',
          title: 'Revenue officers',
          subtitle: 'Manage field access and see who is collecting today.',
          trailing: FilledButton.icon(
            onPressed: () => _showAddOfficerDialog(),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: const Text('Invite officer'),
            style: FilledButton.styleFrom(backgroundColor: _green),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children:
              const [
                    _MetricData(
                      'Active officers',
                      '42',
                      '6 wards represented',
                      Icons.groups_outlined,
                      Color(0xFFEAF0FE),
                      Color(0xFF496BC0),
                    ),
                    _MetricData(
                      'Signed in today',
                      '36',
                      '+4 vs yesterday',
                      Icons.login_rounded,
                      Color(0xFFE5F3EC),
                      _green,
                    ),
                    _MetricData(
                      'Needs attention',
                      '3',
                      'Access review',
                      Icons.person_search_outlined,
                      Color(0xFFFFF3E5),
                      Color(0xFFB87824),
                    ),
                  ]
                  .map(
                    (metric) =>
                        SizedBox(width: 250, child: _StatCard(data: metric)),
                  )
                  .toList(),
        ),
        const SizedBox(height: 18),
        _Panel(
          title: 'Team directory',
          subtitle: 'Sample officer records',
          child: Column(
            children: [
              for (final officer in officers)
                _ActionListTile(
                  icon: Icons.badge_outlined,
                  avatar: officer.$1,
                  title: officer.$2,
                  subtitle: '${officer.$3} · Last active ${officer.$4}',
                  trailing: _StatusTag(
                    label: officer.$5,
                    positive: officer.$5 == 'Active',
                  ),
                  onTap: () =>
                      widget.onMessage('${officer.$2} · ${officer.$3}'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddOfficerDialog() {
    final name = TextEditingController();
    final email = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Invite a revenue officer'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Work email'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onMessage(
                'Officer invitation is available in the connected admin service.',
              );
            },
            child: const Text('Send invite'),
          ),
        ],
      ),
    ).whenComplete(() {
      name.dispose();
      email.dispose();
    });
  }

  Widget _profile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'YOUR ACCOUNT',
          title: 'My profile',
          subtitle: 'Account details and field assignment.',
        ),
        const SizedBox(height: 20),
        _Panel(
          title: 'Personal information',
          subtitle: 'Sample workspace profile',
          child: Column(
            children: const [
              _ProfileLine(label: 'Full name', value: 'Jane Wanjiku'),
              _ProfileLine(
                label: 'Work email',
                value: 'jane.wanjiku@nairobi.go.ke',
              ),
              _ProfileLine(label: 'Role', value: 'Revenue officer'),
              _ProfileLine(label: 'County', value: 'Nairobi City County'),
              _ProfileLine(label: 'Assigned ward', value: 'Westlands'),
              _ProfileLine(label: 'Staff ID', value: 'NCC-RO-0184'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Security',
          subtitle: 'Keep your collection account secure',
          child: Column(
            children: [
              _ActionListTile(
                icon: Icons.key_outlined,
                title: 'Change password',
                subtitle: 'Choose a strong password you do not use elsewhere',
                onTap: () => widget.onMessage(
                  'Password changes require the connected account service.',
                ),
              ),
              _ActionListTile(
                icon: Icons.devices_outlined,
                title: 'Signed-in devices',
                subtitle: 'This Windows desktop · Active now',
                onTap: () => widget.onMessage(
                  'Device management is ready for the connected account service.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'PREFERENCES',
          title: 'Settings',
          subtitle: 'Tune receipts, synchronization, and your workspace.',
        ),
        const SizedBox(height: 20),
        _Panel(
          title: 'Collection preferences',
          subtitle: 'Choose how the app supports your daily work',
          child: Column(
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _emailReceipts,
                onChanged: (value) => setState(() => _emailReceipts = value),
                title: const Text(
                  'Email receipt copies',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Send a copy to the payer when an email is available.',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
                activeThumbColor: _green,
              ),
              const Divider(color: _line),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _syncOnWifi,
                onChanged: (value) => setState(() => _syncOnWifi = value),
                title: const Text(
                  'Sync only on Wi-Fi',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Keep queued collections on this device until Wi-Fi is available.',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
                activeThumbColor: _green,
              ),
              const Divider(color: _line),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _compactMode,
                onChanged: (value) => setState(() => _compactMode = value),
                title: const Text(
                  'Compact tables',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Show more rows at once on wide screens.',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
                activeThumbColor: _green,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Language and appearance',
          subtitle: 'More workspace preferences',
          child: const _GuidanceRow(
            icon: Icons.language_rounded,
            text: 'English · Light theme · CountyPay green',
          ),
        ),
      ],
    );
  }

  Widget _about() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageIntro(
          eyebrow: 'ABOUT',
          title: 'CountyPay',
          subtitle:
              'A digital platform for transparent, reliable county revenue collection.',
        ),
        const SizedBox(height: 22),
        _Panel(
          title: 'Built for field operations',
          subtitle: 'Offline-ready collection workflows for Kenya’s counties',
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CountyPay gives revenue teams one place to record collections, issue receipts, and follow sync status across the county.',
                style: TextStyle(color: _muted, fontSize: 13, height: 1.6),
              ),
              SizedBox(height: 20),
              _AboutFeature(
                icon: Icons.wifi_off_rounded,
                title: 'Offline-first',
                detail: 'Continue field work when a network is unavailable.',
              ),
              _AboutFeature(
                icon: Icons.phone_android_rounded,
                title: 'M-Pesa ready',
                detail: 'Support trusted mobile payment confirmation.',
              ),
              _AboutFeature(
                icon: Icons.insights_outlined,
                title: 'Operational insight',
                detail: 'Monitor revenue activity by service and ward.',
              ),
              SizedBox(height: 12),
              Text(
                'Version 1.0.0 · Preview workspace',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _previewBanner(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF7E9),
      border: Border.all(color: const Color(0xFFF4E7C8)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.info_outline_rounded,
          color: Color(0xFFB87824),
          size: 19,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF725522),
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _transactionList(List<_TransactionRow> rows) {
    final wide = MediaQuery.sizeOf(context).width > 820;
    if (!wide) {
      return Column(
        children: [
          for (final row in rows)
            _ActionListTile(
              icon: row.method == 'Cash'
                  ? Icons.payments_outlined
                  : Icons.phone_android_rounded,
              title: row.service,
              subtitle: '${row.reference} · ${row.payer} · ${row.time}',
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    row.amount,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _StatusTag(label: row.status, positive: row.status == 'Paid'),
                ],
              ),
              onTap: () => widget.onNavigate(AppRoutes.receiptPreview),
            ),
        ],
      );
    }
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text('RECEIPT', style: _TableHeader.style),
              ),
              Expanded(
                flex: 3,
                child: Text('SERVICE / PAYER', style: _TableHeader.style),
              ),
              Expanded(
                flex: 2,
                child: Text('PAYMENT METHOD', style: _TableHeader.style),
              ),
              Expanded(
                child: Text(
                  'AMOUNT',
                  textAlign: TextAlign.right,
                  style: _TableHeader.style,
                ),
              ),
              SizedBox(
                width: 86,
                child: Text(
                  'STATUS',
                  textAlign: TextAlign.right,
                  style: _TableHeader.style,
                ),
              ),
            ],
          ),
        ),
        const Divider(color: _line, height: 1),
        for (final row in rows)
          InkWell(
            onTap: () => widget.onNavigate(AppRoutes.receiptPreview),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      row.reference,
                      style: const TextStyle(
                        color: _green,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.service,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          row.payer,
                          style: const TextStyle(color: _muted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      row.method,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.amount,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 86,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _StatusTag(
                        label: row.status,
                        positive: row.status == 'Paid',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PageIntro extends StatelessWidget {
  const _PageIntro({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 700;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: const TextStyle(
                  color: Color(0xFF147D64),
                  fontSize: 9,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  color: const Color(0xFF142F3B),
                  fontSize: compact ? 22 : 27,
                  height: 1.1,
                  letterSpacing: -.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF75858B),
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        if (!compact && trailing != null) ...[
          const SizedBox(width: 14),
          trailing!,
        ],
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFE8EEEB)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x06142F3B),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF142F3B),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF75858B),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            ?action,
          ],
        ),
        const SizedBox(height: 18),
        child,
      ],
    ),
  );
}

class _MetricData {
  const _MetricData(
    this.label,
    this.value,
    this.trend,
    this.icon,
    this.tint,
    this.color,
  );
  final String label;
  final String value;
  final String trend;
  final IconData icon;
  final Color tint;
  final Color color;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});
  final _MetricData data;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFE8EEEB)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: data.tint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(data.icon, color: data.color, size: 18),
            ),
            const Spacer(),
            Text(
              data.trend,
              style: TextStyle(
                color: data.color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          data.value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF142F3B),
            fontSize: 21,
            letterSpacing: -.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          data.label,
          style: const TextStyle(
            color: Color(0xFF75858B),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _RevenueChart extends StatelessWidget {
  const _RevenueChart();
  static const values = [0.36, 0.48, 0.41, 0.68, 0.56, 0.83, 0.72];
  static const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  children: [
                    if (i == 5)
                      const Text(
                        'KES 86k',
                        style: TextStyle(
                          color: Color(0xFF147D64),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    if (i == 5) const SizedBox(height: 5),
                    Container(
                      height: 128 * values[i],
                      decoration: BoxDecoration(
                        color: i == 5
                            ? const Color(0xFF147D64)
                            : const Color(0xFFD8EAE2),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      days[i],
                      style: const TextStyle(
                        color: Color(0xFF75858B),
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),
      const Row(
        children: [
          Icon(Icons.trending_up_rounded, color: Color(0xFF147D64), size: 16),
          SizedBox(width: 5),
          Text(
            'Revenue is up 12.8% over the previous period',
            style: TextStyle(
              color: Color(0xFF147D64),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ],
  );
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.positive});
  final String label;
  final bool positive;
  @override
  Widget build(BuildContext context) {
    final color = positive ? const Color(0xFF147D64) : const Color(0xFFB87824);
    final bg = positive ? const Color(0xFFE7F4ED) : const Color(0xFFFFF2DE);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _TransactionRow {
  const _TransactionRow(
    this.reference,
    this.service,
    this.payer,
    this.amount,
    this.method,
    this.time,
    this.status,
  );
  final String reference;
  final String service;
  final String payer;
  final String amount;
  final String method;
  final String time;
  final String status;
}

class _TableHeader {
  static const style = TextStyle(
    color: Color(0xFF9AA7AA),
    fontSize: 9,
    fontWeight: FontWeight.w800,
    letterSpacing: .6,
  );
}

class _GuidanceRow extends StatelessWidget {
  const _GuidanceRow({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: const Color(0xFF147D64), size: 19),
      const SizedBox(width: 11),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF53646B),
            fontSize: 11,
            height: 1.5,
          ),
        ),
      ),
    ],
  );
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.detail,
    required this.onTap,
  });
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final String detail;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(19),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Container(
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFFE8EEEB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFF142F3B),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              description,
              style: const TextStyle(
                color: Color(0xFF75858B),
                fontSize: 11,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              detail,
              style: TextStyle(
                color: iconColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 17),
            const Row(
              children: [
                Text(
                  'Continue',
                  style: TextStyle(
                    color: Color(0xFF147D64),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(width: 5),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Color(0xFF147D64),
                  size: 15,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF75858B), fontSize: 11),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF142F3B),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _ActionListTile extends StatelessWidget {
  const _ActionListTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.avatar,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? avatar;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    onTap: onTap,
    leading: avatar == null
        ? Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F5F3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFF147D64)),
          )
        : CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFEAF0FE),
            child: Text(
              avatar!,
              style: const TextStyle(
                color: Color(0xFF496BC0),
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
    title: Text(
      title,
      style: const TextStyle(
        color: Color(0xFF142F3B),
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        subtitle,
        style: const TextStyle(color: Color(0xFF75858B), fontSize: 10),
      ),
    ),
    trailing: trailing,
  );
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.color,
    required this.title,
    required this.body,
  });
  final Color color;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFF142F3B),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: const TextStyle(
                color: Color(0xFF75858B),
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ReportData {
  const _ReportData(this.title, this.description, this.icon, this.updated);
  final String title;
  final String description;
  final IconData icon;
  final String updated;
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.data, required this.onTap});
  final _ReportData data;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EEEB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0FE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(data.icon, size: 19, color: const Color(0xFF496BC0)),
            ),
            const SizedBox(height: 14),
            Text(
              data.title,
              style: const TextStyle(
                color: Color(0xFF142F3B),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              data.description,
              style: const TextStyle(
                color: Color(0xFF75858B),
                fontSize: 10,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    data.updated,
                    style: const TextStyle(
                      color: Color(0xFF75858B),
                      fontSize: 9,
                    ),
                  ),
                ),
                const Text(
                  'Prepare',
                  style: TextStyle(
                    color: Color(0xFF147D64),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Color(0xFF147D64),
                  size: 13,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ServiceData {
  _ServiceData(this.name, this.category, this.fee, this.active, this.activity);
  final String name;
  final String category;
  final String fee;
  bool active;
  final String activity;
}

class _ServiceListTile extends StatelessWidget {
  const _ServiceListTile({
    required this.service,
    required this.onEdit,
    required this.onToggle,
  });
  final _ServiceData service;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    leading: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFFE5F3EC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.receipt_long_outlined,
        color: Color(0xFF147D64),
        size: 18,
      ),
    ),
    title: Text(
      service.name,
      style: const TextStyle(
        color: Color(0xFF142F3B),
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        '${service.category} · ${service.activity}',
        style: const TextStyle(color: Color(0xFF75858B), fontSize: 10),
      ),
    ),
    trailing: SizedBox(
      width: 160,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              service.fee,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF142F3B),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: service.active,
            onChanged: onToggle,
            activeThumbColor: const Color(0xFF147D64),
          ),
          IconButton(
            tooltip: 'Edit service',
            onPressed: onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              size: 17,
              color: Color(0xFF75858B),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileLine extends StatelessWidget {
  const _ProfileLine({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF75858B), fontSize: 11),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF142F3B),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _AboutFeature extends StatelessWidget {
  const _AboutFeature({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F3EC),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: const Color(0xFF147D64), size: 17),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF142F3B),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                style: const TextStyle(color: Color(0xFF75858B), fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _BillQrReader extends StatefulWidget {
  const _BillQrReader({required this.onScanned});
  final ValueChanged<String> onScanned;
  @override
  State<_BillQrReader> createState() => _BillQrReaderState();
}

class _BillQrReaderState extends State<_BillQrReader> {
  final _key = GlobalKey(debugLabel: 'county-pay-qr-reader');
  final _input = TextEditingController();
  QRViewController? _controller;
  bool _permissionGranted = true;
  bool _accepted = false;
  @override
  void dispose() {
    _input.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    if (_accepted || raw.trim().isEmpty) return;
    _accepted = true;
    final controller = _controller;
    if (controller != null) {
      unawaited(controller.pauseCamera().catchError((Object _) {}));
    }
    widget.onScanned(raw.trim());
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (PlatformUtils.isMobile && _permissionGranted)
        SizedBox(
          height: 280,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: QRView(
              key: _key,
              onQRViewCreated: (controller) {
                _controller = controller;
                controller.scannedDataStream.listen((barcode) {
                  if (barcode.code != null) _submit(barcode.code!);
                });
              },
              onPermissionSet: (_, granted) {
                if (mounted) setState(() => _permissionGranted = granted);
              },
              overlay: QrScannerOverlayShape(
                borderColor: const Color(0xFF74C7A1),
                borderRadius: 14,
                borderLength: 25,
                borderWidth: 5,
                cutOutSize: 208,
              ),
            ),
          ),
        )
      else
        Container(
          height: 210,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF2F6F4),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                color: Color(0xFF147D64),
                size: 52,
              ),
              const SizedBox(height: 10),
              Text(
                PlatformUtils.isMobile
                    ? 'Camera access is unavailable'
                    : 'Paste a bill QR link on this device',
                style: const TextStyle(color: Color(0xFF75858B), fontSize: 11),
              ),
            ],
          ),
        ),
      const SizedBox(height: 14),
      TextField(
        controller: _input,
        decoration: const InputDecoration(
          labelText: 'Paste bill link',
          hintText: 'countypay://bill?v=1&service=…',
          prefixIcon: Icon(Icons.link_rounded),
        ),
      ),
      const SizedBox(height: 11),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: () {
            _accepted = false;
            _submit(_input.text);
          },
          icon: const Icon(Icons.check_rounded, size: 17),
          label: const Text('Use bill details'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF147D64),
          ),
        ),
      ),
    ],
  );
}
