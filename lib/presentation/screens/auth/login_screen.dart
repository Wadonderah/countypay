import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../config/routes.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (_formKey.currentState!.validate()) {
      context.read<AuthCubit>().login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 920;
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(wide ? 40 : 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(child: _brandPanel(compact: false)),
                            const SizedBox(width: 24),
                            Expanded(child: _loginPanel(isLoading: isLoading)),
                          ],
                        )
                      : Column(
                          children: [
                            _brandPanel(compact: true),
                            const SizedBox(height: 18),
                            _loginPanel(isLoading: isLoading),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _brandPanel({required bool compact}) => Container(
    height: compact ? null : 600,
    constraints: compact ? const BoxConstraints(minHeight: 190) : null,
    padding: EdgeInsets.all(compact ? 22 : 42),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF163A42), Color(0xFF0D6654), Color(0xFF137B63)],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -38,
          top: -48,
          child: Container(
            width: compact ? 110 : 230,
            height: compact ? 110 : 230,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: .1),
                width: 24,
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .18),
                    ),
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'CountyPay',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.4,
                  ),
                ),
              ],
            ),
            if (!compact) const Spacer(),
            const SizedBox(height: 26),
            Text(
              'Revenue work,\nwith clarity.',
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 26 : 42,
                height: 1.08,
                letterSpacing: -1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'A secure workspace for county collections, receipts, and field operations.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: .78),
                fontSize: compact ? 13 : 15,
                height: 1.6,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 34),
              const _LoginValue(
                icon: Icons.verified_user_outlined,
                text: 'Access tailored to your county role',
              ),
              const SizedBox(height: 18),
              const _LoginValue(
                icon: Icons.cloud_sync_outlined,
                text: 'Built for low-connectivity field work',
              ),
              const Spacer(),
              Text(
                'COUNTY REVENUE PLATFORM',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .55),
                  letterSpacing: 1.6,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );

  Widget _loginPanel({required bool isLoading}) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: const Color(0xFFE5ECE8)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x120F3B31),
          blurRadius: 36,
          offset: Offset(0, 18),
        ),
      ],
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'SIGN IN',
            style: TextStyle(
              color: Color(0xFF147D64),
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Welcome back',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: const Color(0xFF142F3B),
              fontWeight: FontWeight.w800,
              letterSpacing: -.6,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Sign in with the account issued by your county administrator.',
            style: TextStyle(color: Color(0xFF71817B), height: 1.5),
          ),
          const SizedBox(height: 30),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enabled: !isLoading,
            decoration: const InputDecoration(
              labelText: 'Work email',
              hintText: 'name@county.go.ke',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter your work email';
              }
              if (!value.contains('@')) return 'Enter a valid email address';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!isLoading) _handleLogin();
            },
            enabled: !isLoading,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Enter your password';
              return null;
            },
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: isLoading
                  ? null
                  : () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.forgotPassword),
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: isLoading ? null : _handleLogin,
              icon: isLoading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(isLoading ? 'Signing in' : 'Sign in securely'),
            ),
          ),
          const SizedBox(height: 24),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shield_outlined, size: 15, color: Color(0xFF71817B)),
              SizedBox(width: 7),
              Text(
                'Protected county access',
                style: TextStyle(color: Color(0xFF71817B), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Need help? Contact your county administrator.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF87958F), fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _LoginValue extends StatelessWidget {
  const _LoginValue({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: const Color(0xFF9BD7BE), size: 19),
      const SizedBox(width: 11),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 13),
        ),
      ),
    ],
  );
}

// Made with Bob
