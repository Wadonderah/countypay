import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/routes.dart';
import '../../../domain/entities/ward.dart';
import '../../../domain/enums/kenyan_county.dart';
import '../../../domain/enums/user_role.dart';
import '../../../domain/repositories/service_repository_interface.dart';
import '../../blocs/auth/auth_signup_state.dart';
import '../../blocs/auth/signup_cubit.dart';

/// Signup form for a user whose role has already been selected on
/// [RoleSelectionScreen]. All fields are mandatory; Revenue Officers also
/// pick a ward scoped to their chosen county.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  static const _primary = Color(0xFF147D64);
  static const _bg = Color(0xFFF2F6F4);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _employeeIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _wardFallbackController = TextEditingController();

  KenyanCounty? _selectedCounty;
  Ward? _selectedWard;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  // Ward loading state
  List<Ward> _wards = [];
  bool _wardsLoading = false;
  bool _wardsError = false;

  @override
  void dispose() {
    _nameController.dispose();
    _employeeIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _wardFallbackController.dispose();
    super.dispose();
  }

  // ── Ward loading ─────────────────────────────────────────────────────────

  Future<void> _loadWards(KenyanCounty county) async {
    if (widget.role != UserRole.revenueOfficer) return;
    setState(() {
      _wardsLoading = true;
      _wardsError = false;
      _wards = [];
      _selectedWard = null;
    });
    try {
      final repo = context.read<ServiceRepositoryInterface>();
      final all = await repo.getWards(activeOnly: true);
      final filtered = all
          .where((w) => w.countyId == county.toJson())
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      if (mounted) {
        setState(() {
          _wards = filtered;
          _wardsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _wardsLoading = false;
          _wardsError = true;
        });
      }
    }
  }

  // ── Submission ───────────────────────────────────────────────────────────

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final wardId = widget.role == UserRole.revenueOfficer
        ? (_wardsError
              ? _wardFallbackController.text.trim()
              : _selectedWard?.id)
        : null;

    context.read<SignupCubit>().signUp(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      role: widget.role,
      county: _selectedCounty!,
      employeeId: _employeeIdController.text.trim(),
      wardId: wardId,
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignupCubit>(
      create: (_) => SignupCubit(),
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          foregroundColor: const Color(0xFF142F3B),
          title: Text(
            'Sign up as ${widget.role.displayName}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: -.4,
            ),
          ),
        ),
        body: BlocConsumer<SignupCubit, AuthSignupState>(
          listener: _handleState,
          builder: (context, state) {
            final isLoading = state is AuthSignupLoading;
            return SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildFormCard(isLoading: isLoading),
                          const SizedBox(height: 16),
                          _CountyBadge(
                            county: _selectedCounty,
                            role: widget.role,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: isLoading ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: _primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: isLoading
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                    ),
                              label: Text(
                                isLoading ? 'Creating account…' : 'Create account',
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 15,
                                color: Color(0xFF71817B),
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Your data is county-scoped and encrypted.',
                                style: TextStyle(
                                  color: Color(0xFF71817B),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _handleState(BuildContext context, AuthSignupState state) {
    if (state is AuthSignupSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account created! Please sign in.'),
          backgroundColor: Color(0xFF147D64),
        ),
      );
      // Pop back to login (or the root of the auth stack).
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );
    } else if (state is AuthSignupError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildFormCard({required bool isLoading}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5ECE8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F3B31),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'ACCOUNT DETAILS',
            style: TextStyle(
              color: _primary,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          _field(
            controller: _nameController,
            label: 'Full name',
            hint: 'Jane Doe',
            icon: Icons.person_outline_rounded,
            enabled: !isLoading,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your full name' : null,
          ),
          const SizedBox(height: 14),
          _field(
            controller: _employeeIdController,
            label: 'Employee ID',
            hint: 'e.g. EMP-00123',
            icon: Icons.badge_outlined,
            enabled: !isLoading,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your employee ID' : null,
          ),
          const SizedBox(height: 14),
          _countyDropdown(isLoading: isLoading),
          if (widget.role == UserRole.revenueOfficer) ...[
            const SizedBox(height: 14),
            _wardSection(isLoading: isLoading),
          ],
          const SizedBox(height: 14),
          _field(
            controller: _emailController,
            label: 'Work email',
            hint: 'name@county.go.ke',
            icon: Icons.alternate_email_rounded,
            keyboardType: TextInputType.emailAddress,
            enabled: !isLoading,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Enter your work email';
              if (!v.contains('@')) return 'Enter a valid email address';
              return null;
            },
          ),
          const SizedBox(height: 14),
          _passwordField(
            controller: _passwordController,
            label: 'Password',
            obscure: _obscurePassword,
            enabled: !isLoading,
            onToggle: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Enter a password';
              if (v.length < 8) return 'Password must be at least 8 characters';
              return null;
            },
          ),
          const SizedBox(height: 14),
          _passwordField(
            controller: _confirmPasswordController,
            label: 'Confirm password',
            obscure: _obscureConfirm,
            enabled: !isLoading,
            onToggle: () =>
                setState(() => _obscureConfirm = !_obscureConfirm),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Confirm your password';
              if (v != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  // ── Individual field helpers ──────────────────────────────────────────────

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool enabled,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      validator: validator,
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required bool enabled,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: obscure ? 'Show password' : 'Hide password',
          icon: Icon(
            obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: onToggle,
        ),
      ),
      validator: validator,
    );
  }

  Widget _countyDropdown({required bool isLoading}) {
    return DropdownButtonFormField<KenyanCounty>(
      value: _selectedCounty,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'County',
        prefixIcon: Icon(Icons.location_on_outlined),
      ),
      items: KenyanCounty.values
          .map(
            (c) => DropdownMenuItem(value: c, child: Text(c.displayName)),
          )
          .toList(),
      onChanged: isLoading
          ? null
          : (county) {
              setState(() => _selectedCounty = county);
              if (county != null) _loadWards(county);
            },
      validator: (v) => v == null ? 'Select your county' : null,
    );
  }

  Widget _wardSection({required bool isLoading}) {
    if (_selectedCounty == null) {
      return const Text(
        'Select a county first to load its wards.',
        style: TextStyle(color: Color(0xFF71817B), fontSize: 13),
      );
    }

    if (_wardsLoading) {
      return const Row(
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text(
            'Loading wards…',
            style: TextStyle(color: Color(0xFF71817B), fontSize: 13),
          ),
        ],
      );
    }

    if (_wardsError) {
      return _field(
        controller: _wardFallbackController,
        label: 'Ward (enter manually)',
        hint: 'e.g. Central Ward',
        icon: Icons.map_outlined,
        enabled: !isLoading,
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? 'Enter your ward' : null,
      );
    }

    if (_wards.isEmpty) {
      return const Text(
        'No wards found for the selected county.',
        style: TextStyle(color: Color(0xFF71817B), fontSize: 13),
      );
    }

    return DropdownButtonFormField<Ward>(
      value: _selectedWard,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Ward',
        prefixIcon: Icon(Icons.map_outlined),
      ),
      items: _wards
          .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
          .toList(),
      onChanged: isLoading
          ? null
          : (ward) => setState(() => _selectedWard = ward),
      validator: (v) => v == null ? 'Select your ward' : null,
    );
  }
}

// ── County badge ─────────────────────────────────────────────────────────────

class _CountyBadge extends StatelessWidget {
  const _CountyBadge({required this.county, required this.role});

  final KenyanCounty? county;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final countyName = county?.displayName ?? '—';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F4EF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFA8D5C2)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_outlined,
            color: Color(0xFF147D64),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  color: Color(0xFF142F3B),
                  fontSize: 13,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: 'You are signing up as '),
                  TextSpan(
                    text: role.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' for '),
                  TextSpan(
                    text: '$countyName County',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
