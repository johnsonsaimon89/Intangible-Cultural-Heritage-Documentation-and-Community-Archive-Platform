import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../services/firebase_providers.dart';
import 'registration_notifier.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  final VoidCallback onLoginSelected;
  const RegistrationScreen({super.key, required this.onLoginSelected});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    _pageController.animateToPage(page, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<RegistrationState>(registrationProvider, (previous, next) {
      if (previous?.stage != next.stage) {
        _goToPage(next.stage);
      }
    });

    final state = ref.watch(registrationProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.person_add_alt_1, size: 48, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          'Create your archive account',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(value: (state.stage + 1) / 4),
        const SizedBox(height: 24),
        SizedBox(
          height: 420,
          child: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _Stage1Basics(),
              _Stage2Intentions(),
              _Stage3Nationality(),
              _Stage4AgeRange(),
            ],
          ),
        ),
        if (state.stage == 0) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: widget.onLoginSelected,
            child: const Text('I already have an account'),
          ),
        ]
      ],
    );
  }
}

class _Stage1Basics extends ConsumerStatefulWidget {
  @override
  ConsumerState<_Stage1Basics> createState() => _Stage1BasicsState();
}

class _Stage1BasicsState extends ConsumerState<_Stage1Basics> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedCountryCode = '255';
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    final state = ref.read(registrationProvider);
    _nameController.text = state.fullName;
    _usernameController.text = state.username;
    _selectedCountryCode = state.countryCode;
    _phoneController.text = state.phone;
    _emailController.text = state.email;
    _passwordController.text = state.password;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Returns null if strong, otherwise returns the error message.
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter a password';
    if (value.length < 8) return 'At least 8 characters required';
    if (!value.contains(RegExp(r'[A-Z]'))) return 'Include at least one uppercase letter';
    if (!value.contains(RegExp(r'[0-9]'))) return 'Include at least one number';
    if (!value.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]'))) return 'Include at least one special character';
    return null;
  }

  /// Returns a 0.0–1.0 strength score and a label.
  (double, String, Color) _passwordStrength(String password) {
    int score = 0;
    if (password.length >= 8) score++;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]'))) score++;
    if (password.length >= 12) score++;
    switch (score) {
      case 0:
      case 1: return (0.2, 'Weak', Colors.red);
      case 2: return (0.4, 'Fair', Colors.orange);
      case 3: return (0.6, 'Good', Colors.yellow.shade700);
      case 4: return (0.8, 'Strong', Colors.lightGreen);
      default: return (1.0, 'Very Strong', Colors.green);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Full name'),
            validator: (value) => value == null || value.isEmpty ? 'Enter your name' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _usernameController,
            decoration: const InputDecoration(labelText: 'Username'),
            validator: (value) => value == null || value.isEmpty ? 'Enter a username' : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: () {
                  showCountryPicker(
                    context: context,
                    showPhoneCode: true,
                    onSelect: (Country country) {
                      setState(() {
                        _selectedCountryCode = country.phoneCode;
                      });
                    },
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).colorScheme.outline),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('+$_selectedCountryCode'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  keyboardType: TextInputType.phone,
                  validator: (value) => value == null || value.isEmpty ? 'Enter your phone number' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: (value) => value == null || !value.contains('@') ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: _validatePassword,
          ),
          const SizedBox(height: 8),
          if (_passwordController.text.isNotEmpty) Builder(
            builder: (context) {
              final (progress, label, color) = _passwordStrength(_passwordController.text);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      color: color,
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Password strength: $label',
                    style: TextStyle(fontSize: 12, color: color),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                ref.read(registrationProvider.notifier).updateBasics(
                  name: _nameController.text.trim(),
                  username: _usernameController.text.trim(),
                  countryCode: _selectedCountryCode,
                  phone: _phoneController.text.trim(),
                  email: _emailController.text.trim(),
                  password: _passwordController.text,
                );
              }
            },
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next'),
          ),
        ],
      ),
    );
  }
}

class _Stage2Intentions extends ConsumerWidget {
  final List<String> availableIntentions = [
    'Explore Archives',
    'Upload Media',
    'Academic Research',
    'Community Engagement',
    'Cultural Preservation',
    'Other'
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registrationProvider);
    return ListView(
      children: [
        Text('How do you plan to use this app?', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: availableIntentions.map((intent) {
            final isSelected = state.intentions.contains(intent);
            return FilterChip(
              label: Text(intent),
              selected: isSelected,
              onSelected: (_) => ref.read(registrationProvider.notifier).toggleIntention(intent),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            TextButton(
              onPressed: () => ref.read(registrationProvider.notifier).previousStage(),
              child: const Text('Back'),
            ),
            const Spacer(),
            FilledButton(
              onPressed: state.intentions.isEmpty ? null : () => ref.read(registrationProvider.notifier).nextStage(),
              child: const Text('Next'),
            ),
          ],
        )
      ],
    );
  }
}

class _Stage3Nationality extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registrationProvider);
    final notifier = ref.read(registrationProvider.notifier);

    return ListView(
      children: [
        Text('Nationality & Residence', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        ListTile(
          title: Text(state.nationality.isEmpty ? 'Select Nationality' : state.nationality),
          trailing: const Icon(Icons.arrow_drop_down),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(4),
          ),
          onTap: () {
            showCountryPicker(
              context: context,
              showPhoneCode: false,
              onSelect: (Country country) {
                notifier.updateNationality(country.name);
                if (state.residentInSameCountry) {
                  notifier.updateResidence(country.name);
                }
              },
            );
          },
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          title: const Text('I reside in the same country'),
          value: state.residentInSameCountry,
          onChanged: (val) {
            if (val != null) {
              notifier.updateResidentInSameCountry(val);
              if (val) {
                notifier.updateResidence(state.nationality);
              } else {
                notifier.updateResidence('');
              }
            }
          },
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        if (!state.residentInSameCountry) ...[
          const SizedBox(height: 16),
          ListTile(
            title: Text(state.residence.isEmpty ? 'Select Residence' : state.residence),
            trailing: const Icon(Icons.arrow_drop_down),
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Theme.of(context).colorScheme.outline),
              borderRadius: BorderRadius.circular(4),
            ),
            onTap: () {
              showCountryPicker(
                context: context,
                showPhoneCode: false,
                onSelect: (Country country) {
                  notifier.updateResidence(country.name);
                },
              );
            },
          ),
        ],
        const SizedBox(height: 24),
        Row(
          children: [
            TextButton(
              onPressed: () => notifier.previousStage(),
              child: const Text('Back'),
            ),
            const Spacer(),
            FilledButton(
              onPressed: (state.nationality.isEmpty || state.residence.isEmpty)
                  ? null
                  : () => notifier.nextStage(),
              child: const Text('Next'),
            ),
          ],
        )
      ],
    );
  }
}

class _Stage4AgeRange extends ConsumerWidget {
  final List<String> ageRanges = ['Under 18', '18 - 24', '25 - 34', '35 - 44', '45 - 54', '55+'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registrationProvider);
    return ListView(
      children: [
        Text('What is your age range?', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        ...ageRanges.map((range) => RadioListTile<String>(
          title: Text(range),
          value: range,
          groupValue: state.ageRange,
          onChanged: (val) {
            if (val != null) ref.read(registrationProvider.notifier).updateAgeRange(val);
          },
        )).toList(),
        const SizedBox(height: 24),
        Row(
          children: [
            TextButton(
              onPressed: state.isLoading ? null : () => ref.read(registrationProvider.notifier).previousStage(),
              child: const Text('Back'),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: (state.ageRange.isEmpty || state.isLoading) ? null : () async {
                final notifier = ref.read(registrationProvider.notifier);
                notifier.setLoading(true);
                try {
                  await ref.read(authServiceProvider).register(
                    fullName: state.fullName,
                    username: state.username,
                    email: state.email,
                    password: state.password,
                    countryCode: state.countryCode,
                    phone: state.phone,
                    intentions: state.intentions,
                    nationality: state.nationality,
                    residence: state.residence,
                    residentInSameCountry: state.residentInSameCountry,
                    ageRange: state.ageRange,
                  );
                  if (context.mounted) context.go('/');
                } catch (e) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                } finally {
                  notifier.setLoading(false);
                }
              },
              icon: state.isLoading 
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check),
              label: const Text('Complete Registration'),
            ),
          ],
        )
      ],
    );
  }
}
