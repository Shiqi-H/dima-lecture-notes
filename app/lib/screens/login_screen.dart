import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/user_providers.dart';
import '../services/auth_service.dart';

/// Signs in or creates an account. The router leaves this page on its own once
/// the user is signed in.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _emailField = GlobalKey<FormFieldState<String>>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(AuthService auth) action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await action(ref.read(authServiceProvider));
    } on AuthException catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  void _submit() {
    if (_busy || !_form.currentState!.validate()) return;
    final email = _email.text.trim();
    _run(
      (auth) => _creatingAccount
          ? auth.register(email, _password.text)
          : auth.signIn(email, _password.text),
    );
  }

  void _resetPassword() {
    if (!_emailField.currentState!.validate()) return;
    final email = _email.text.trim();
    _run((auth) async {
      await auth.sendPasswordReset(email);
      if (!mounted) return;
      // the same message also if there is no such account
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('If $email has an account, we sent it an email'),
        ),
      );
    });
  }

  String? _validateEmail(String? value) =>
      value != null && RegExp(r'^\S+@\S+\.\S+$').hasMatch(value.trim())
      ? null
      : 'Enter your email address';

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    if (_creatingAccount && value.length < 8) return 'At least 8 characters';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final action = _creatingAccount ? 'Create account' : 'Sign in';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _form,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Lecture Notes',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 32),
                      TextFormField(
                        key: _emailField,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        autofillHints: [
                          _creatingAccount
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                        ),
                        validator: _validatePassword,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_error case final error?) ...[
                        const SizedBox(height: 16),
                        Text(
                          error,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Text(action),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _creatingAccount = !_creatingAccount;
                                _error = null;
                              }),
                        child: Text(
                          _creatingAccount
                              ? 'I already have an account'
                              : 'Create a new account',
                        ),
                      ),
                      if (!_creatingAccount)
                        TextButton(
                          onPressed: _busy ? null : _resetPassword,
                          child: const Text('Forgot your password?'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
