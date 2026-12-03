import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';

import '../../../core/utils/bill_qr_payload.dart';
import '../../../core/utils/platform_utils.dart';

class OfficerDashboardScreen extends StatefulWidget {
  const OfficerDashboardScreen({super.key});

  @override
  State<OfficerDashboardScreen> createState() => _OfficerDashboardScreenState();
}

class _OfficerDashboardScreenState extends State<OfficerDashboardScreen> {
  static const _ink = Color(0xFF173B35);
  static const _green = Color(0xFF197A61);
  static const _canvas = Color(0xFFF4F7F5);
  static const _muted = Color(0xFF788781);
  static const _services = [
    'Parking fee',
    'Market stall rent',
    'Single business permit',
    'Land rates',
  ];

  final _paymentFormKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  final _accountController = TextEditingController();
  final _currency = NumberFormat.currency(
    locale: 'en_KE',
    symbol: 'KSh ',
    decimalDigits: 0,
  );

  int _selectedPage = 0;
  String _selectedService = _services.first;
  String _paymentMethod = 'M-Pesa';
  String _activityFilter = 'All';

  final List<_Payment> _payments = [
    _Payment(
      reference: 'CP-2048',
      service: 'Business permit',
      payer: 'Amina Wanjiku',
      amount: 2500,
      method: 'M-Pesa',
      time: '10:42 AM',
      status: _PaymentStatus.complete,
    ),
    _Payment(
      reference: 'CP-2047',
      service: 'Market stall rent',
      payer: 'Peter Otieno',
      amount: 800,
      method: 'Cash',
      time: '10:18 AM',
      status: _PaymentStatus.complete,
    ),
    _Payment(
      reference: 'CP-2046',
      service: 'Parking fee',
      payer: 'James Mwangi',
      amount: 200,
      method: 'M-Pesa',
      time: '9:56 AM',
      status: _PaymentStatus.pending,
    ),
    _Payment(
      reference: 'CP-2045',
      service: 'Single business permit',
      payer: 'Grace Njeri',
      amount: 4200,
      method: 'Cash',
      time: '9:31 AM',
      status: _PaymentStatus.complete,
    ),
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedPage,
          children: [
            _buildDashboard(),
            _buildNewPayment(),
            _buildActivity(),
            _buildProfile(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDDEEE8),
        selectedIndex: _selectedPage,
        onDestinationSelected: (index) => setState(() => _selectedPage = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Payment',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final today = DateFormat('EEEE, d MMMM').format(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        _dashboardHeader(),
        const SizedBox(height: 24),
        Text('Good morning, Jane', style: _titleStyle(25)),
        const SizedBox(height: 5),
        Text('$today  ·  Revenue officer', style: const TextStyle(color: _muted, fontSize: 13)),
        const SizedBox(height: 20),
        _revenueCard(),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _metricCard(
                icon: Icons.receipt_long_rounded,
                label: 'Payments today',
                value: '26',
                footnote: '+4 from yesterday',
                tint: const Color(0xFFE9F2ED),
                iconColor: _green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _metricCard(
                icon: Icons.cloud_upload_outlined,
                label: 'Waiting to sync',
                value: '3',
                footnote: 'Saved on this device',
                tint: const Color(0xFFFFF2DE),
                iconColor: const Color(0xFFB66A14),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        _sectionHeading('Quick actions'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _quickAction(
                icon: Icons.add_rounded,
                label: 'New payment',
                color: _green,
                onTap: () => setState(() => _selectedPage = 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _quickAction(
                icon: Icons.qr_code_scanner_rounded,
                label: 'Scan QR',
                color: const Color(0xFF496DB3),
                onTap: _showScannerPreview,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _quickAction(
                icon: Icons.history_rounded,
                label: 'History',
                color: const Color(0xFF9A5B31),
                onTap: () => setState(() => _selectedPage = 2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 17),
        _syncNotice(),
        const SizedBox(height: 25),
        _sectionHeading(
          'Recent payments',
          action: TextButton(
            onPressed: () => setState(() => _selectedPage = 2),
            child: const Text('See all'),
          ),
        ),
        const SizedBox(height: 8),
        ..._payments.take(3).map((payment) => _paymentTile(payment)),
        const SizedBox(height: 5),
        const Center(
          child: Text(
            'Sample data · Payments are not sent',
            style: TextStyle(color: _muted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _dashboardHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 23),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('COUNTYPAY', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: _ink)),
              SizedBox(height: 3),
              Text('Nairobi City County', style: TextStyle(fontSize: 11, color: _muted)),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => _showMessage('You’re all caught up.'),
          icon: const Icon(Icons.notifications_none_rounded, color: _ink),
        ),
        const CircleAvatar(
          radius: 19,
          backgroundColor: Color(0xFFDCEAE3),
          child: Text('JW', style: TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  Widget _revenueCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF173B35), Color(0xFF26745E)],
        ),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.payments_outlined, color: Color(0xFFC6E6D9), size: 19),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'TODAY’S COLLECTION',
                  style: TextStyle(color: Color(0xFFD6E8E0), fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
                child: const Row(
                  children: [
                    Icon(Icons.arrow_upward_rounded, size: 12, color: Color(0xFFD6EFC2)),
                    SizedBox(width: 3),
                    Text('12.8%', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(_currency.format(_todayRevenue), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.7)),
          const SizedBox(height: 5),
          const Text('Compared with yesterday', style: TextStyle(color: Color(0xFFC6DDD4), fontSize: 12)),
          const SizedBox(height: 20),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.16)),
          const SizedBox(height: 13),
          const Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, size: 16, color: Color(0xFFD6EFC2)),
              SizedBox(width: 7),
              Text('23 completed', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              SizedBox(width: 17),
              Icon(Icons.schedule_rounded, size: 16, color: Color(0xFFFFD28C)),
              SizedBox(width: 6),
              Text('3 pending', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  double get _todayRevenue => 48250 + _payments.fold<double>(0, (sum, payment) => sum + (payment.isNew ? payment.amount : 0));

  Widget _metricCard({
    required IconData icon,
    required String label,
    required String value,
    required String footnote,
    required Color tint,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 12),
          Text(value, style: _titleStyle(23)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 7),
          Text(footnote, style: TextStyle(color: iconColor, fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, {Widget? action}) {
    return Row(
      children: [
        Expanded(child: Text(title, style: _titleStyle(17))),
        if (action != null) action,
      ],
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 5),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(height: 8),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _syncNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: const Color(0xFFEAF2ED), borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          const Icon(Icons.sync_rounded, color: _green, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ready to sync', style: TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
                SizedBox(height: 3),
                Text('3 payments are saved on this device', style: TextStyle(color: _muted, fontSize: 10)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _showMessage('Demo preview: sync is not connected yet.'),
            child: const Text('Sync now', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _paymentTile(_Payment payment) {
    final isPending = payment.status == _PaymentStatus.pending;
    final methodIcon = payment.method == 'Cash' ? Icons.payments_outlined : Icons.phone_android_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 41,
            height: 41,
            decoration: BoxDecoration(color: const Color(0xFFEAF2ED), borderRadius: BorderRadius.circular(13)),
            child: Icon(methodIcon, color: _green, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(payment.service, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${payment.payer}  ·  ${payment.time}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_currency.format(payment.amount), style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              _statusPill(isPending ? 'Pending' : 'Complete', isPending),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusPill(String label, bool pending) {
    final color = pending ? const Color(0xFF9B621A) : _green;
    final background = pending ? const Color(0xFFFFF0D8) : const Color(0xFFE5F2EB);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700)),
    );
  }

  Widget _buildNewPayment() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        _pageHeading('New payment', 'Record a county revenue collection.'),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFFF3DF), borderRadius: BorderRadius.circular(15)),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: Color(0xFFA66B21), size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('Preview mode · This form does not charge or contact a payer.', style: TextStyle(color: Color(0xFF755323), fontSize: 12, height: 1.4))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Form(
          key: _paymentFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _formLabel('Revenue service'),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _scanBillQr,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const Text('Scan bill QR'),
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _selectedService,
                decoration: _inputDecoration('Choose a service', Icons.receipt_long_outlined),
                items: _services.map((service) => DropdownMenuItem(value: service, child: Text(service))).toList(),
                onChanged: (value) => setState(() => _selectedService = value ?? _services.first),
              ),
              const SizedBox(height: 17),
              _formLabel('Amount'),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _inputDecoration('0.00', Icons.payments_outlined).copyWith(prefixText: 'KSh  '),
                validator: (value) {
                  final amount = double.tryParse(value?.replaceAll(',', '').trim() ?? '');
                  if (amount == null || !amount.isFinite || amount <= 0) {
                    return 'Enter an amount greater than zero';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 17),
              _formLabel('Bill or account reference (optional)'),
              TextFormField(
                controller: _accountController,
                textCapitalization: TextCapitalization.characters,
                decoration: _inputDecoration('e.g. STALL-204', Icons.tag_rounded),
              ),
              const SizedBox(height: 17),
              _formLabel('Payment method'),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'M-Pesa', label: Text('M-Pesa'), icon: Icon(Icons.phone_android_rounded)),
                  ButtonSegment(value: 'Cash', label: Text('Cash'), icon: Icon(Icons.payments_outlined)),
                ],
                selected: {_paymentMethod},
                onSelectionChanged: (value) => setState(() => _paymentMethod = value.first),
              ),
              if (_paymentMethod == 'M-Pesa') ...[
                const SizedBox(height: 17),
                _formLabel('Payer phone number'),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: _inputDecoration('07XX XXX XXX', Icons.phone_outlined),
                  validator: (value) {
                    if (_paymentMethod != 'M-Pesa') return null;
                    final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
                    if (digits.length < 9) return 'Enter a valid phone number';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _recordDemoPayment,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Continue'),
                style: FilledButton.styleFrom(
                  backgroundColor: _ink,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivity() {
    final visiblePayments = _payments.where((payment) {
      if (_activityFilter == 'Pending') return payment.status == _PaymentStatus.pending;
      if (_activityFilter == 'Complete') return payment.status == _PaymentStatus.complete;
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        _pageHeading('Activity', 'Your recent collections on this device.'),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17)),
          child: Row(
            children: [
              const Expanded(child: Text('Today', style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600))),
              Text('${_payments.length} payments', style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Text(_currency.format(_payments.fold<double>(0, (sum, p) => sum + p.amount)), style: const TextStyle(color: _green, fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 17),
        Wrap(
          spacing: 8,
          children: ['All', 'Complete', 'Pending'].map((filter) {
            final selected = filter == _activityFilter;
            return ChoiceChip(
              label: Text(filter),
              selected: selected,
              onSelected: (_) => setState(() => _activityFilter = filter),
              selectedColor: const Color(0xFFDDEEE8),
              labelStyle: TextStyle(color: selected ? _ink : _muted, fontSize: 12, fontWeight: FontWeight.w600),
              side: BorderSide(color: selected ? const Color(0xFFDDEEE8) : const Color(0xFFE2E9E5)),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        if (visiblePayments.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 46),
            child: Center(child: Text('No payments in this filter.', style: TextStyle(color: _muted))),
          )
        else
          ...visiblePayments.map((payment) => _paymentTile(payment)),
        const SizedBox(height: 8),
        const Center(child: Text('Sample activity · Not connected to the server', style: TextStyle(color: _muted, fontSize: 11))),
      ],
    );
  }

  Widget _buildProfile() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        _pageHeading('Profile', 'Your account and device settings.'),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(21)),
          child: const Row(
            children: [
              CircleAvatar(radius: 27, backgroundColor: Color(0xFFDCEAE3), child: Text('JW', style: TextStyle(color: _ink, fontWeight: FontWeight.w800))),
              SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Jane Wanjiku', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    Text('Revenue Officer  ·  Nairobi County', style: TextStyle(color: Color(0xFFC6DDD4), fontSize: 11)),
                  ],
                ),
              ),
              Icon(Icons.verified_user_outlined, color: Color(0xFFC6E6D9), size: 21),
            ],
          ),
        ),
        const SizedBox(height: 19),
        _profileItem(Icons.badge_outlined, 'Staff ID', 'NCC-RO-0184'),
        _profileItem(Icons.location_on_outlined, 'Assigned ward', 'Westlands'),
        _profileItem(Icons.cloud_done_outlined, 'Device sync', '3 records waiting'),
        _profileItem(Icons.help_outline_rounded, 'Help and support', 'Contact your county administrator'),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _showMessage('Sign out is disabled in this preview.'),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF9E4741),
            side: const BorderSide(color: Color(0xFFE7C9C6)),
            minimumSize: const Size.fromHeight(49),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 18),
        const Center(child: Text('CountyPay preview  ·  Version 1.0.0', style: TextStyle(color: _muted, fontSize: 11))),
      ],
    );
  }

  Widget _profileItem(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          Icon(icon, color: _green, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700))),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(color: _muted, fontSize: 11))),
        ],
      ),
    );
  }

  Widget _pageHeading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: _titleStyle(25)),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13)),
      ],
    );
  }

  Widget _formLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 19, color: _muted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E9E5))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E9E5))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _green, width: 1.5)),
    );
  }

  Future<void> _recordDemoPayment() async {
    if (!_paymentFormKey.currentState!.validate()) return;
    final amount = double.parse(_amountController.text.replaceAll(',', '').trim());
    final now = DateTime.now();
    final payment = _Payment(
      reference: 'CP-${2049 + _payments.where((item) => item.isNew).length}',
      service: _selectedService,
      payer: _paymentMethod == 'M-Pesa'
          ? _phoneController.text.trim()
          : (_accountController.text.trim().isEmpty
                ? 'Walk-in payer'
                : _accountController.text.trim()),
      amount: amount,
      method: _paymentMethod,
      time: DateFormat('h:mm a').format(now),
      status: _paymentMethod == 'M-Pesa' ? _PaymentStatus.pending : _PaymentStatus.complete,
      isNew: true,
    );

    _Payment? duplicate;
    for (final existing in _payments) {
      final age = now.difference(existing.createdAt);
      if (existing.isNew &&
          age >= Duration.zero &&
          age <= const Duration(minutes: 10) &&
          existing.service.toLowerCase() == payment.service.toLowerCase() &&
          existing.amountMinor == payment.amountMinor &&
          existing.method == payment.method &&
          payment.payer != 'Walk-in payer' &&
          _normalizedIdentity(existing.payer) ==
              _normalizedIdentity(payment.payer)) {
        duplicate = existing;
        break;
      }
    }

    if (duplicate != null) {
      final matchedPayment = duplicate;
      final shouldContinue = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.content_copy_rounded, color: Color(0xFFB66A14)),
          title: const Text('Possible duplicate collection'),
          content: Text(
            'A matching ${payment.method} collection for ${payment.payer} '
            'was recorded as ${matchedPayment.reference} a few minutes ago. '
            'Check the activity list before continuing.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Review activity'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Record anyway'),
            ),
          ],
        ),
      );
      if (!mounted || shouldContinue == null) return;
      if (!shouldContinue) {
        setState(() => _selectedPage = 2);
        return;
      }
    }

    setState(() {
      _payments.insert(0, payment);
      _amountController.clear();
      _phoneController.clear();
      _accountController.clear();
      _selectedPage = 2;
    });
    _showMessage('Demo payment added to this device. No payment was sent.');
  }

  Future<void> _showScannerPreview() async {
    setState(() => _selectedPage = 1);
    await _scanBillQr();
  }

  Future<void> _scanBillQr() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _BillQrScannerDialog(),
    );
    if (!mounted || code == null) return;

    try {
      final bill = BillQrPayload.parse(code);
      String? service;
      for (final availableService in _services) {
        if (availableService.toLowerCase() == bill.service.toLowerCase()) {
          service = availableService;
          break;
        }
      }
      if (service == null) {
        _showMessage('This bill is not in the available county services.');
        return;
      }
      final matchedService = service;

      setState(() {
        _selectedService = matchedService;
        _amountController.text = (bill.amountMinor / 100).toStringAsFixed(2);
        _accountController.text = bill.accountReference ?? '';
        _selectedPage = 1;
      });
      _showMessage('Bill details loaded. Review them before continuing.');
    } on FormatException catch (error) {
      _showMessage(error.message);
    }
  }

  String _normalizedIdentity(String value) {
    var digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10 && digits.startsWith('0')) {
      digits = '254${digits.substring(1)}';
    } else if (digits.length == 9) {
      digits = '254$digits';
    }
    if (digits.length >= 9) return digits;
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  TextStyle _titleStyle(double size) => TextStyle(color: _ink, fontSize: size, fontWeight: FontWeight.w800, letterSpacing: -0.4);
}

enum _PaymentStatus { complete, pending }

class _Payment {
  _Payment({
    required this.reference,
    required this.service,
    required this.payer,
    required this.amount,
    required this.method,
    required this.time,
    required this.status,
    this.isNew = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String reference;
  final String service;
  final String payer;
  final double amount;
  final String method;
  final String time;
  final _PaymentStatus status;
  final bool isNew;
  final DateTime createdAt;

  int get amountMinor => (amount * 100).round();
}

class _BillQrScannerDialog extends StatefulWidget {
  const _BillQrScannerDialog();

  @override
  State<_BillQrScannerDialog> createState() => _BillQrScannerDialogState();
}

class _BillQrScannerDialogState extends State<_BillQrScannerDialog> {
  final _qrKey = GlobalKey(debugLabel: 'county-pay-bill-qr');
  final _manualCodeController = TextEditingController();
  QRViewController? _controller;
  bool _cameraPermissionGranted = true;
  bool _codeAccepted = false;

  @override
  void dispose() {
    _manualCodeController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _acceptCode(String code) {
    if (!mounted || _codeAccepted || code.trim().isEmpty) return;
    _codeAccepted = true;
    final controller = _controller;
    if (controller != null) {
      unawaited(controller.pauseCamera().catchError((Object _) {}));
    }
    Navigator.of(context).pop(code.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Scan a county bill', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 7),
            const Text(
              'Scanning only fills in bill details. Confirm the service and amount before recording.',
              style: const TextStyle(
                color: Color(0xFF788781),
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            if (PlatformUtils.isMobile && _cameraPermissionGranted)
              SizedBox(
                height: 205,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: QRView(
                    key: _qrKey,
                    onQRViewCreated: (controller) {
                      _controller = controller;
                      controller.scannedDataStream.listen((barcode) {
                        final code = barcode.code;
                        if (code != null) _acceptCode(code);
                      });
                    },
                    onPermissionSet: (_, granted) {
                      if (mounted) {
                        setState(() => _cameraPermissionGranted = granted);
                      }
                    },
                    overlay: QrScannerOverlayShape(
                      borderColor: const Color(0xFF9BD5B8),
                      borderRadius: 14,
                      borderLength: 24,
                      borderWidth: 6,
                      cutOutSize: 172,
                    ),
                  ),
                ),
              )
            else
              Container(
                height: 120,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4F1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  PlatformUtils.isMobile
                      ? 'Camera access is unavailable. Paste a bill code below.'
                      : 'Camera scanning is available on mobile. Paste a bill code below.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF788781),
                    fontSize: 12,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _manualCodeController,
              decoration: InputDecoration(
                labelText: 'Or paste a bill QR code',
                hintText: 'countypay://bill?...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              minLines: 1,
              maxLines: 2,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _acceptCode(_manualCodeController.text),
                  child: const Text('Use bill code'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
