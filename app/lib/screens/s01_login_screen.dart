import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/validation.dart';
import '../viewmodels/auth_view_model.dart';
import '../l10n/lang.dart';

/// S-01 Prijava (US-01).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool register}) async {
    final vm = context.read<AuthViewModel>();
    vm.clearError();
    if (!_form.currentState!.validate()) return;
    if (register) {
      await vm.register(_email.text, _password.text);
    } else {
      await vm.signIn(_email.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.garage, size: 64, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 8),
                  Text('GarageShare',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  Text(tr('Prijava', 'Sign in'), textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(labelText: tr('E-naslov', 'Email'), border: OutlineInputBorder()),
                    validator: validateEmail,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: _hidePassword,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: tr('Geslo', 'Password'),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _hidePassword ? tr('Pokaži geslo', 'Show password') : tr('Skrij geslo', 'Hide password'),
                        icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _hidePassword = !_hidePassword),
                      ),
                    ),
                    validator: validatePassword,
                  ),
                  if (vm.error != null) ...[
                    const SizedBox(height: 16),
                    Text(vm.error!,
                        key: const Key('authError'),
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: vm.busy ? null : () => _submit(register: false),
                    child: Text(tr('Prijava', 'Sign in')),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: vm.busy ? null : () => _submit(register: true),
                    child: Text(tr('Registracija', 'Register')),
                  ),
                  if (vm.busy) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
