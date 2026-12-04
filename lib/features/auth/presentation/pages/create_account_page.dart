import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../security/authorization/roles.dart';
import '../../../../shared/widgets/pig_world_icon.dart';
import '../providers/auth_providers.dart';
import '../../../onboarding/presentation/providers/onboarding_provider.dart';

class CreateAccountPage extends ConsumerStatefulWidget {
  const CreateAccountPage({super.key});

  @override
  ConsumerState<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends ConsumerState<CreateAccountPage> {
  static const _roles = [
    (
      UserRole.farmOwner,
      'Farm owner',
      'Create a new farm and control its policies.',
    ),
    (
      UserRole.farmManager,
      'Farm manager',
      'Join an existing farm with an owner-shared code.',
    ),
    (
      UserRole.farmWorker,
      'Farm worker',
      'Join an existing farm with an owner-shared code.',
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _farmName = TextEditingController();
  final _inviteCode = TextEditingController();
  final _malePigCount = TextEditingController(text: '0');
  final _femalePigCount = TextEditingController();
  UserRole _role = UserRole.farmOwner;
  bool _submitting = false;
  bool _herdCountsInitialized = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final selectedRoles = ref.read(onboardingProvider).roles;
    if (selectedRoles.isNotEmpty) {
      _role = selectedRoles.first;
    }
    if (!_herdCountsInitialized) {
      _femalePigCount.text = '${ref.read(onboardingProvider).motherPigCount}';
      _herdCountsInitialized = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _farmName.dispose();
    _inviteCode.dispose();
    _malePigCount.dispose();
    _femalePigCount.dispose();
    super.dispose();
  }

  bool get _needsInviteCode => _role != UserRole.farmOwner;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final challenge = await ref.read(registerUseCaseProvider)(
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        password: _password.text,
        role: _role,
        farmName: _role == UserRole.farmOwner ? _farmName.text.trim() : null,
        inviteCode: _needsInviteCode ? _inviteCode.text.trim() : null,
        motherPigCount: ref.read(onboardingProvider).motherPigCount,
        malePigCount: int.parse(_malePigCount.text.trim()),
        femalePigCount: int.parse(_femalePigCount.text.trim()),
        pigletGroups: ref
            .read(onboardingProvider)
            .pigletGroups
            .map((group) => group.toJson())
            .toList(),
        pregnantPigCount: ref.read(onboardingProvider).pregnantPigCount,
      );
      if (mounted) {
        context.go(
          Uri(
            path: AppRoutes.otpVerification,
            queryParameters: {
              'challengeId': challenge.id,
              'destination': challenge.destination,
              'rememberMe': 'true',
              'nextRoute': _role == UserRole.farmOwner
                  ? AppRoutes.subscription
                  : AppRoutes.home,
              'registration': 'true',
              if (_role == UserRole.farmOwner)
                'farmName': _farmName.text.trim(),
            },
          ).toString(),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create account')),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Join Pig World Smart',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            const Text('Set up your account to start managing your farm.'),
            const SizedBox(height: 24),
            DropdownButtonFormField<UserRole>(
              initialValue: _role,
              decoration: const InputDecoration(
                labelText: 'Account type',
                prefixIcon: PigWorldIcon('team', size: 18),
              ),
              items: [
                for (final entry in _roles)
                  DropdownMenuItem(value: entry.$1, child: Text(entry.$2)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _role = value);
              },
              validator: (value) =>
                  value == null ? 'Choose an account type.' : null,
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: MediaQuery.of(context).disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              child: Text(
                _roles.firstWhere((entry) => entry.$1 == _role).$3,
                key: ValueKey(_role),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                prefixIcon: PigWorldIcon('phone', size: 18),
              ),
              validator: (value) => (value == null || value.trim().length < 8)
                  ? 'Enter a valid phone number.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: PigWorldIcon('profile', size: 18),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter your full name.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: PigWorldIcon('email', size: 18),
              ),
              validator: (value) => (value == null || !value.contains('@'))
                  ? 'Enter a valid email.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                prefixIcon: PigWorldIcon('lock', size: 18),
              ),
              validator: (value) => (value == null || value.length < 8)
                  ? 'Use at least 8 characters.'
                  : null,
            ),
            const SizedBox(height: 16),
            if (_role == UserRole.farmOwner)
              Column(
                children: [
                  TextFormField(
                    controller: _farmName,
                    decoration: const InputDecoration(
                      labelText: 'Farm name',
                      prefixIcon: PigWorldIcon('farm', size: 18),
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Name your farm.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _femalePigCount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Female pigs (sows/gilts)',
                      prefixIcon: Icon(Icons.female),
                    ),
                    validator: _validatePigCount,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _malePigCount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Male pigs (boars)',
                      prefixIcon: Icon(Icons.male),
                    ),
                    validator: _validatePigCount,
                  ),
                ],
              )
            else
              TextFormField(
                controller: _inviteCode,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Owner invite code',
                  prefixIcon: PigWorldIcon('farmmembers', size: 18),
                  helperText:
                      'Optional. You can request a farm after creating your account.',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter the invite code from your farm owner.'
                    : null,
              ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create account'),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutes.login),
              child: const Text('Back to sign in'),
            ),
          ],
        ),
      ),
    ),
  );

  String? _validatePigCount(String? value) {
    final count = int.tryParse(value?.trim() ?? '');
    if (count == null || count < 0) return 'Enter a whole number (0 or more).';
    return null;
  }
}
