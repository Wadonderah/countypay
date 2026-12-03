import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dialog for M-Pesa PIN input and payment confirmation
class MpesaPinDialog extends StatefulWidget {
  final String phoneNumber;
  final double amount;
  final String serviceName;
  final VoidCallback onConfirm;

  const MpesaPinDialog({
    Key? key,
    required this.phoneNumber,
    required this.amount,
    required this.serviceName,
    required this.onConfirm,
  }) : super(key: key);

  @override
  State<MpesaPinDialog> createState() => _MpesaPinDialogState();

  /// Show the M-Pesa PIN dialog
  static Future<bool?> show({
    required BuildContext context,
    required String phoneNumber,
    required double amount,
    required String serviceName,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => MpesaPinDialog(
        phoneNumber: phoneNumber,
        amount: amount,
        serviceName: serviceName,
        onConfirm: () {
          Navigator.of(context).pop(true);
        },
      ),
    );
  }
}

class _MpesaPinDialogState extends State<MpesaPinDialog> {
  final List<TextEditingController> _pinControllers = List.generate(
    4,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (index) => FocusNode());

  @override
  void dispose() {
    for (var controller in _pinControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  bool get _isPinComplete {
    return _pinControllers.every((controller) => controller.text.isNotEmpty);
  }

  void _handlePinInput(int index, String value) {
    if (value.isNotEmpty && index < 3) {
      _focusNodes[index + 1].requestFocus();
    }
    setState(() {});
  }

  void _handleBackspace(int index) {
    if (_pinControllers[index].text.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // M-Pesa Logo/Icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.phone_android,
                size: 48,
                color: Colors.green.shade700,
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              'M-Pesa Payment',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Instructions
            Text(
              'Enter your M-Pesa PIN to complete payment',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Payment Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Service', widget.serviceName),
                  const SizedBox(height: 8),
                  _buildDetailRow('Phone', widget.phoneNumber),
                  const Divider(height: 24),
                  _buildDetailRow(
                    'Amount',
                    'KES ${widget.amount.toStringAsFixed(2)}',
                    isAmount: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // PIN Input Fields
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                4,
                (index) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _buildPinField(index),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isPinComplete ? widget.onConfirm : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: Colors.green,
                    ),
                    child: const Text('Confirm'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Security Note
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Secure M-Pesa Transaction',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isAmount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            fontWeight: isAmount ? FontWeight.bold : FontWeight.normal,
            fontSize: isAmount ? 18 : 14,
            color: isAmount ? Colors.green.shade700 : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildPinField(int index) {
    return SizedBox(
      width: 50,
      height: 60,
      child: TextField(
        controller: _pinControllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        obscureText: true,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          counterText: '',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.green.shade700, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (value) => _handlePinInput(index, value),
        onTap: () {
          // Clear field on tap for easier re-entry
          _pinControllers[index].clear();
        },
      ),
    );
  }
}

/// Simple M-Pesa confirmation dialog without PIN
class MpesaConfirmationDialog extends StatelessWidget {
  final String phoneNumber;
  final double amount;
  final String serviceName;

  const MpesaConfirmationDialog({
    Key? key,
    required this.phoneNumber,
    required this.amount,
    required this.serviceName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.phone_android, color: Colors.green.shade700),
          const SizedBox(width: 8),
          const Text('Confirm M-Pesa Payment'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Service: $serviceName'),
          const SizedBox(height: 8),
          Text('Phone: $phoneNumber'),
          const SizedBox(height: 8),
          Text(
            'Amount: KES ${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.green.shade700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You will receive an M-Pesa prompt on your phone',
                    style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          child: const Text('Send Prompt'),
        ),
      ],
    );
  }

  static Future<bool?> show({
    required BuildContext context,
    required String phoneNumber,
    required double amount,
    required String serviceName,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => MpesaConfirmationDialog(
        phoneNumber: phoneNumber,
        amount: amount,
        serviceName: serviceName,
      ),
    );
  }
}

// Made with Bob
