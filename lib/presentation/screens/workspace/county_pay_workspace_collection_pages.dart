part of 'county_pay_workspace.dart';

extension _CollectionWorkspacePages on _WorkspacePageBodyState {
  Widget _overview() {
    final cfo = widget.role == _Role.cfo || widget.role == _Role.admin;
    final supervisor = widget.role == _Role.supervisor;
    final authState = context.watch<AuthCubit>().state;
    final name = authState is AuthAuthenticated
        ? authState.user.name.trim().split(RegExp(r'\s+')).first
        : 'there';
    final title = cfo
        ? 'Revenue at a glance'
        : supervisor
        ? 'Your wards, at a glance'
        : 'Good morning, $name';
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
                  style: FilledButton.styleFrom(
                    backgroundColor: _WorkspacePageBodyState._green,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _previewBanner(
          'Illustrative sample data · live county totals and transactions are not connected yet.',
        ),
        const SizedBox(height: 20),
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
          child: _transactionList(
            _WorkspacePageBodyState._sampleTransactions.take(4).toList(),
          ),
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
        onChanged: (value) => _update(() => _period = value ?? 'This week'),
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
                    color: _WorkspacePageBodyState._ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                entry.$2,
                style: const TextStyle(
                  color: _WorkspacePageBodyState._ink,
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
    final visible = _WorkspacePageBodyState._sampleTransactions.where((
      transaction,
    ) {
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
            style: FilledButton.styleFrom(
              backgroundColor: _WorkspacePageBodyState._green,
            ),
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
                      onChanged: (value) => _update(() => _query = value),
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
                    onSelected: (value) => _update(() => _filter = value),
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
                    style: TextStyle(color: _WorkspacePageBodyState._muted),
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
                        _update(() => _service = value ?? _service),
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
                      color: _WorkspacePageBodyState._ink,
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
                        _update(() => _method = value.first),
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
                        backgroundColor: _WorkspacePageBodyState._green,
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
        icon: const Icon(
          Icons.fact_check_outlined,
          color: _WorkspacePageBodyState._green,
          size: 32,
        ),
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
          color: _WorkspacePageBodyState._green,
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
                border: Border.all(color: _WorkspacePageBodyState._line),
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
                      color: _WorkspacePageBodyState._green,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'NAIROBI CITY COUNTY',
                    style: TextStyle(
                      color: _WorkspacePageBodyState._ink,
                      letterSpacing: 1.1,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Official revenue receipt',
                    style: TextStyle(
                      color: _WorkspacePageBodyState._muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'KES 8,500',
                    style: TextStyle(
                      color: _WorkspacePageBodyState._ink,
                      fontSize: 34,
                      letterSpacing: -1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const _StatusTag(label: 'SAMPLE · PAID', positive: true),
                  const SizedBox(height: 22),
                  const Divider(color: _WorkspacePageBodyState._line),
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
                    style: TextStyle(
                      color: _WorkspacePageBodyState._muted,
                      fontSize: 10,
                    ),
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
              try {
                final bill = BillQrPayload.parse(payload);
                const supportedServices = [
                  'Single business permit',
                  'Market stall rent',
                  'Parking fee',
                  'Land rates',
                ];
                String? matchedService;
                for (final service in supportedServices) {
                  if (service.toLowerCase() == bill.service.toLowerCase()) {
                    matchedService = service;
                    break;
                  }
                }
                if (matchedService == null) {
                  widget.onMessage(
                    'This bill is for an unsupported service: ${bill.service}.',
                  );
                  return false;
                }

                _update(() {
                  _scannedBill = payload;
                  _service = matchedService!;
                  _amount.text = (bill.amountMinor / 100).toStringAsFixed(2);
                  _account.text = bill.accountReference ?? '';
                });
                widget.onMessage(
                  'Bill details loaded. Review them before continuing.',
                );
                widget.onNavigate(AppRoutes.newPayment);
                return true;
              } on FormatException catch (error) {
                widget.onMessage(error.message);
                return false;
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
              style: const TextStyle(
                color: _WorkspacePageBodyState._ink,
                fontSize: 12,
              ),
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
}

class _BillQrReader extends StatefulWidget {
  const _BillQrReader({required this.onScanned});
  final bool Function(String payload) onScanned;
  @override
  State<_BillQrReader> createState() => _BillQrReaderState();
}

class _BillQrReaderState extends State<_BillQrReader> {
  final _key = GlobalKey(debugLabel: 'county-pay-qr-reader');
  final _input = TextEditingController();
  MobileScannerController? _controller;
  bool _permissionGranted = true;
  bool _accepted = false;
  bool _flashEnabled = false;
  String? _scanError;
  @override
  void dispose() {
    _input.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    if (_accepted || raw.trim().isEmpty) return;
    final normalized = raw.trim();
    try {
      BillQrPayload.parse(normalized);
    } on FormatException catch (error) {
      setState(() {
        _scanError = error.message;
        _accepted = true;
      });
      _controller?.stop();
      return;
    }

    final accepted = widget.onScanned(normalized);
    if (!accepted) {
      setState(() {
        _scanError = 'Review the bill details and try another QR code.';
        _accepted = true;
      });
      _controller?.stop();
      return;
    }

    _accepted = true;
    _scanError = null;
    _controller?.stop();
  }

  Future<void> _toggleFlash() async {
    try {
      await _controller?.toggleTorch();
      if (mounted) setState(() => _flashEnabled = !_flashEnabled);
    } catch (_) {
      if (mounted) {
        setState(() => _scanError = 'Flash is unavailable on this camera.');
      }
    }
  }

  Future<void> _flipCamera() async {
    try {
      await _controller?.switchCamera();
    } catch (_) {
      if (mounted) {
        setState(() => _scanError = 'The camera could not be switched.');
      }
    }
  }

  Future<void> _resumeCamera() async {
    setState(() {
      _accepted = false;
      _scanError = null;
    });
    await _controller?.start();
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
            child: MobileScanner(
              key: _key,
              controller: _controller ??= MobileScannerController(),
              onDetect: (capture) {
                final barcode = capture.barcodes.firstOrNull;
                if (barcode?.rawValue != null) _submit(barcode!.rawValue!);
              },
              errorBuilder: (context, error, child) {
                if (error.errorCode ==
                    MobileScannerErrorCode.permissionDenied) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _permissionGranted = false);
                  });
                }
                return child ?? const SizedBox.shrink();
              },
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
      if (PlatformUtils.isMobile && _permissionGranted) ...[
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _toggleFlash,
              icon: Icon(
                _flashEnabled
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
              ),
              label: Text(_flashEnabled ? 'Flash on' : 'Flash off'),
            ),
            OutlinedButton.icon(
              onPressed: _flipCamera,
              icon: const Icon(Icons.cameraswitch_outlined),
              label: const Text('Switch camera'),
            ),
            if (_accepted)
              TextButton.icon(
                onPressed: _resumeCamera,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Scan again'),
              ),
          ],
        ),
      ],
      if (_scanError != null) ...[
        const SizedBox(height: 8),
        Text(
          _scanError!,
          style: const TextStyle(color: Color(0xFFB24C46), fontSize: 12),
        ),
      ],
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
            setState(() {
              _accepted = false;
              _scanError = null;
            });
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
