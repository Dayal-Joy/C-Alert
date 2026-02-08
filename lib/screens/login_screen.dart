import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _role;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final extra = GoRouterState.of(context).extra;
    if (extra is Map<String, dynamic>) {
      _role = extra['role'] as String?;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _performLogin() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    setState(() => _isLoading = true);

    try {
      await context.read<AuthProvider>().login(
        _emailCtrl.text.trim(),
        _passCtrl.text,
        asRole: _role ?? 'authority',
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (_role == 'authority') {
        context.go('/authorities_dashboard');
      } else {
        context.go('/home');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      String msg = 'Login failed';
      if (e.toString().contains('Invalid login credentials')) {
        msg = 'Invalid email or password';
      } else {
        msg = e.toString();
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = (_role == 'authority') ? 'Authority' : 'Citizen';

    return Scaffold(
      appBar: AppBar(title: Text('$roleLabel Login')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Email field with validation for authority role
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (value) {
                    final v = (value ?? '').trim();
                    // Authority: strict validation
                    if (_role == 'authority') {
                      if (v.isEmpty) return 'Email is required';
                      if (v.contains(' ')) return 'No spaces allowed in email';

                      // Regex: local and domain must start/end with alphanumeric, single @, valid TLD
                      final emailReg = RegExp(
                        r'^[A-Za-z0-9](?:[A-Za-z0-9._%+\-]{0,62}[A-Za-z0-9])?@[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z]{2,6})+$',
                      );
                      if (!emailReg.hasMatch(v))
                        return 'Enter a valid email (username@example.com)';

                      // Ensure exactly one @
                      if ('@'.allMatches(v).length != 1)
                        return 'Email must contain exactly one @ symbol';

                      return null;
                    }

                    // Citizen: basic checks
                    if (v.isEmpty) return 'Email is required';
                    if (v.contains(' ')) return 'No spaces allowed in email';
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // Password
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Login button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _performLogin,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text('Login as $roleLabel'),
                  ),
                ),

                const SizedBox(height: 12),

                TextButton(
                  onPressed: () => context.go('/start'),
                  child: const Text('Choose different role'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
