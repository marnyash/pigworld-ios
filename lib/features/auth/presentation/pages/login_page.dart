import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/error_handler.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../app/routes/app_routes.dart';
import '../../domain/entities/login_challenge.dart';
import '../../../../shared/widgets/pig_world_icon.dart';
import '../providers/auth_providers.dart';
import '../services/google_sign_in_service.dart';
import '../services/apple_sign_in_service.dart';
import '../widgets/login_form.dart';
import '../widgets/server_settings_dialog.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  bool _agreementAccepted = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE6F1E9),
              AppColors.background,
              AppColors.background,
            ],
            stops: [0, 0.42, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.pagePadding,
                12,
                AppDimensions.pagePadding,
                AppDimensions.spacingLarge,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        tooltip: 'Server address',
                        icon: const Icon(Icons.settings_ethernet),
                        onPressed: () => showServerSettingsDialog(context, ref),
                      ),
                    ),
                    Center(
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/logo.jpeg',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingMedium),
                    Text(
                      'Welcome back',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.deepGreen,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sign in to your Pig World Smart account.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingLarge),
                    LoginForm(
                      canSubmit: _agreementAccepted,
                      consent: CheckboxListTile(
                        key: const ValueKey('login-agreement-checkbox'),
                        value: _agreementAccepted,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        onChanged: (accepted) => setState(
                          () => _agreementAccepted = accepted ?? false,
                        ),
                        title: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('I agree to the '),
                            _AgreementLink(
                              label: 'User Agreement',
                              onTap: () =>
                                  _showAgreement(context, 'User Agreement'),
                            ),
                            const Text(' and '),
                            _AgreementLink(
                              label: 'Privacy Policy',
                              onTap: () =>
                                  _showAgreement(context, 'Privacy Policy'),
                            ),
                            const Text('.'),
                          ],
                        ),
                      ),
                      onSubmit: (identifier, password, rememberMe) async {
                        if (!_agreementAccepted) return;
                        try {
                          final challenge = await ref.read(
                            loginUseCaseProvider,
                          )(identifier, password, rememberMe: rememberMe);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'A sign-in code was sent to your email.',
                                ),
                              ),
                            );
                            context.go(
                              '${AppRoutes.otpVerification}?challengeId=${Uri.encodeComponent(challenge.id)}&destination=${Uri.encodeComponent(challenge.destination)}&rememberMe=$rememberMe&nextRoute=${Uri.encodeComponent(AppRoutes.home)}&registration=false',
                            );
                          }
                        } on ApiException catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.message)),
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Unable to sign in. Please check your credentials and try again.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: AppDimensions.spacingSmall),
                    OutlinedButton.icon(
                      onPressed: !_agreementAccepted ? null : _signInWithGoogle,
                      icon: const PigWorldIcon('google', size: 20),
                      label: const Text('Continue with Google'),
                    ),
                    if (defaultTargetPlatform == TargetPlatform.iOS) ...[
                      const SizedBox(height: AppDimensions.spacingSmall),
                      OutlinedButton.icon(
                        onPressed: !_agreementAccepted
                            ? null
                            : _signInWithApple,
                        icon: const Icon(Icons.apple),
                        label: const Text('Continue with Apple'),
                      ),
                    ],
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        onPressed: () => context.go(AppRoutes.forgotPassword),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingSmall),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'New to Pig World?',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.mutedText,
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go(AppRoutes.createAccount),
                          child: const Text('Create account'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    try {
      final idToken = await GoogleSignInService().signIn();
      final challenge = await ref.read(loginWithGoogleUseCaseProvider)(idToken);
      if (mounted) _goToOtp(challenge);
    } on GoogleSignInConfigurationException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.message.isNotEmpty
                  ? error.message
                  : 'Google sign-in is not configured for this app yet.',
            ),
          ),
        );
      }
    } on GoogleSignInCancelledException {
      return;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google sign-in failed: $error')),
        );
      }
    }
  }

  Future<void> _signInWithApple() async {
    try {
      final idToken = await AppleSignInService().signIn();
      final challenge = await ref.read(loginWithAppleUseCaseProvider)(idToken);
      if (mounted) _goToOtp(challenge);
    } on AppleSignInConfigurationException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on AppleSignInCancelledException {
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Apple sign-in failed. Check the iOS capability and Firebase Apple provider settings, then try again.',
            ),
          ),
        );
      }
    }
  }

  void _goToOtp(LoginChallenge challenge) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('A sign-in code was sent to your email.')),
    );
    context.go(
      Uri(
        path: AppRoutes.otpVerification,
        queryParameters: {
          'challengeId': challenge.id,
          'destination': challenge.destination,
          'rememberMe': 'true',
        },
      ).toString(),
    );
  }

  Future<void> _showAgreement(BuildContext context, String title) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(
            title == 'User Agreement'
                ? 'By using Pig World Smart, you agree to use the app lawfully and provide accurate account and farm information. You are responsible for protecting your sign-in details. Farm information is used to provide farm management features and is handled according to the Privacy Policy. You may stop using the service at any time.'
                : 'Pig World Smart uses account and farm information to provide farm management, support, notifications, and reporting. We use reasonable safeguards to protect this information and do not ask for your password in support messages. Contact support through the in-app customer support page for privacy questions.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _AgreementLink extends StatelessWidget {
  const _AgreementLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.primaryGreen,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
      ),
    ),
  );
}
