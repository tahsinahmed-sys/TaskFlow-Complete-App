import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/taskflow_theme.dart';
import '../../../shared/widgets/taskflow_widgets.dart';
import '../auth_error_message.dart';
import '../providers/auth_provider.dart';
import 'sign_up_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _busy = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool googleSignIn = false,
  }) async {
    setState(() => _busy = true);
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        _showMessage(
          googleSignIn
              ? authErrorMessage(error, operation: AuthOperation.googleSignIn)
              : authErrorMessage(error, operation: AuthOperation.signIn),
        );
      }
    } on GoogleSignInException catch (error) {
      if (mounted && error.code != GoogleSignInExceptionCode.canceled) {
        final message = switch (error.code) {
          GoogleSignInExceptionCode.clientConfigurationError ||
          GoogleSignInExceptionCode.providerConfigurationError =>
            'Google sign-in is not configured for this app yet.',
          _ => 'Google sign-in could not be completed. Please try again.',
        };
        _showMessage(message);
      }
    } catch (error) {
      if (mounted) _showMessage('Sign in failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    await _run(
      () => context.read<AuthStateProvider>().signIn(
        _emailController.text,
        _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: TaskFlowSpacing.pageHorizontal,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: constraints.maxHeight * .07),
                      const Icon(
                        Icons.task_alt,
                        size: 58,
                        color: TaskFlowColors.primary,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'TaskFlow',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TaskFlowColors.text,
                          fontSize: TaskFlowTypography.brandTitle,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Manage tasks & stay notified',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TaskFlowColors.secondaryText,
                          fontSize: TaskFlowTypography.authSubtitle,
                        ),
                      ),
                      SizedBox(height: constraints.maxHeight * .045),
                      TextFormField(
                        controller: _emailController,
                        enabled: !_busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.mail_outline),
                          hintText: 'Email Address',
                        ),
                        validator: validateEmailAddress,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordController,
                        enabled: !_busy,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.lock_outline),
                          hintText: 'Password',
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 19,
                            ),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Enter your password'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: 'Sign In',
                        onPressed: _busy ? null : _submit,
                        isBusy: _busy,
                      ),
                      const SizedBox(height: 18),
                      const _OrDivider(),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _run(
                                () => context
                                    .read<AuthStateProvider>()
                                    .signInWithGoogle(),
                                googleSignIn: true,
                              ),
                        icon: const Text(
                          'G',
                          style: TextStyle(
                            color: TaskFlowColors.googleBlue,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        label: const Text('Continue with Google'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: TaskFlowColors.text,
                          minimumSize: const Size.fromHeight(42),
                          side: const BorderSide(color: TaskFlowColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              TaskFlowSpacing.fieldRadius,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: constraints.maxHeight * .12),
                      Center(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text("Don't have an account? "),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const SignUpScreen(),
                                      ),
                                    ),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Sign Up',
                                style: TextStyle(
                                  color: TaskFlowColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(child: Divider(color: TaskFlowColors.border)),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 10),
        child: Text(
          'OR',
          style: TextStyle(color: TaskFlowColors.secondaryText),
        ),
      ),
      Expanded(child: Divider(color: TaskFlowColors.border)),
    ],
  );
}
