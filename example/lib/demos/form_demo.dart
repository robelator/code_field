import 'package:flutter/material.dart';
import 'package:code_field/code_field.dart';

/// Form-field showcase: email + password + confirm-password + a "tweet-style"
/// length-capped message, all driven by `ValidationPlugin`,
/// `ObscureTextController`, and `MaxLengthPlugin`.
///
/// Pure widget-level wiring — no `TextField`, no `Form`, no
/// `InputDecoration`. The same code runs in a Material app, a Cupertino
/// app, or a pure `WidgetsApp`; this demo happens to use Material chrome
/// (Scaffold + Icons) because Flutter's example runner needs an app shell.
class FormDemo extends StatefulWidget {
  const FormDemo({super.key});

  @override
  State<FormDemo> createState() => _FormDemoState();
}

class _FormDemoState extends State<FormDemo> {
  late final InteractiveTextController _email;
  late final InteractiveTextController _password;
  late final InteractiveTextController _confirm;
  late final InteractiveTextController _message;

  late final ValidationPlugin _emailValidation;
  late final ValidationPlugin _passwordValidation;
  late final ValidationPlugin _confirmValidation;
  late final MaxLengthPlugin _messageLength;

  final _passwordObscure = ObscureTextController();
  final _confirmObscure = ObscureTextController();

  @override
  void initState() {
    super.initState();
    _emailValidation = ValidationPlugin(
      validate: CommonValidators.compose([
        CommonValidators.nonEmpty('Email is required'),
        CommonValidators.email(),
      ]),
    );
    _email = InteractiveTextController(plugins: [_emailValidation]);

    _passwordValidation = ValidationPlugin(
      validate: CommonValidators.password(
        minLength: 8,
        requireUppercase: true,
        requireDigit: true,
      ),
    );
    _password = InteractiveTextController(plugins: [_passwordValidation]);

    _confirmValidation = ValidationPlugin(
      validate: CommonValidators.confirmMatches(
        () => _password.text,
        'Passwords do not match',
      ),
    );
    _confirm = InteractiveTextController(plugins: [_confirmValidation]);
    // Re-validate the confirm field whenever the primary password changes.
    _password.addListener(_confirmValidation.validateNow);

    _messageLength = MaxLengthPlugin(maxLength: 140);
    _message = InteractiveTextController(plugins: [_messageLength]);
  }

  @override
  void dispose() {
    _password.removeListener(_confirmValidation.validateNow);
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _message.dispose();
    _passwordObscure.dispose();
    _confirmObscure.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text(
          'Form-field plugins in one screen: validation, max-length, '
          'obscure-toggle. No InputDecoration, no Form, no boilerplate.',
          style: TextStyle(color: Color(0xFF666666)),
        ),
        const SizedBox(height: 16.0),

        _Field(
          title: 'Email',
          child: ListenableBuilder(
            listenable: _emailValidation.errorListenable,
            builder: (_, _) => InteractiveTextField(
              controller: _email,
              hint: 'you@example.com',
              autofillHints: const [AutofillHints.email],
              keyboardType: TextInputType.emailAddress,
              errorText: _emailValidation.error,
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              decoration: _fieldDecoration(_emailValidation.error != null),
            ),
          ),
        ),

        _Field(
          title: 'Password',
          child: ListenableBuilder(
            listenable: _passwordValidation.errorListenable,
            builder: (_, _) => InteractiveTextField(
              controller: _password,
              hint: 'At least 8 chars, 1 uppercase, 1 digit',
              obscureTextNotifier: _passwordObscure,
              autofillHints: const [AutofillHints.newPassword],
              errorText: _passwordValidation.error,
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              decoration: _fieldDecoration(_passwordValidation.error != null),
              trailing: ObscureTextToggle(
                notifier: _passwordObscure,
                tooltipObscured: 'Show password',
                tooltipRevealed: 'Hide password',
                iconBuilder: (context, isObscured) => Icon(
                  isObscured ? Icons.visibility_off : Icons.visibility,
                  size: 20.0,
                  color: const Color(0xFF666666),
                ),
              ),
            ),
          ),
        ),

        _Field(
          title: 'Confirm password',
          child: ListenableBuilder(
            listenable: _confirmValidation.errorListenable,
            builder: (_, _) => InteractiveTextField(
              controller: _confirm,
              hint: 'Re-enter password',
              obscureTextNotifier: _confirmObscure,
              autofillHints: const [AutofillHints.newPassword],
              errorText: _confirmValidation.error,
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              decoration: _fieldDecoration(_confirmValidation.error != null),
              trailing: ObscureTextToggle(
                notifier: _confirmObscure,
                iconBuilder: (context, isObscured) => Icon(
                  isObscured ? Icons.visibility_off : Icons.visibility,
                  size: 20.0,
                  color: const Color(0xFF666666),
                ),
              ),
            ),
          ),
        ),

        _Field(
          title: 'Message (max 140 chars)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InteractiveTextField(
                controller: _message,
                hint: "What's on your mind?",
                maxLines: 4,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 10.0,
                ),
                decoration: _fieldDecoration(false),
              ),
              const SizedBox(height: 4.0),
              ListenableBuilder(
                listenable: _messageLength.currentLengthListenable,
                builder: (_, _) => Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_messageLength.currentLength}/${_messageLength.maxLength}',
                    style: TextStyle(
                      color: _messageLength.isAtCap
                          ? const Color(0xFFD32F2F)
                          : const Color(0xFF999999),
                      fontSize: 12.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Decoration _fieldDecoration(bool hasError) {
  return BoxDecoration(
    color: const Color(0xFFFAFAFA),
    borderRadius: BorderRadius.circular(8.0),
    border: Border.all(
      color: hasError ? const Color(0xFFD32F2F) : const Color(0xFFE0E0E0),
      width: 1.0,
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: Color(0xFF444444),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
