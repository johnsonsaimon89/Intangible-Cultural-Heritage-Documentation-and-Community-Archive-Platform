import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/page_frame.dart';
import '../../../services/firebase_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _unimplemented(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title is not yet implemented')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final role = ref.watch(userRoleProvider);

    return PageFrame(
      title: 'Settings & Profile',
      subtitle: 'Manage your account and preferences',
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 500,
          child: ListView(
            shrinkWrap: true,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 30,
                          backgroundImage: user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                          child: user?.photoURL == null ? Text((user?.displayName ?? user?.email ?? '?')[0].toUpperCase(), style: const TextStyle(fontSize: 24)) : null,
                        ),
                        title: Text(user?.displayName ?? 'Guest User', style: Theme.of(context).textTheme.titleLarge),
                        subtitle: role.when(data: (value) => Text('Role: $value'), loading: () => const Text('Loading role...'), error: (_, __) => const Text('Role unavailable')),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.manage_accounts),
                        title: const Text('Edit Profile'),
                        subtitle: const Text('Change bio, picture, phone, username'),
                        onTap: () => context.push('/edit-profile'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.folder_copy_outlined),
                        title: const Text('My Uploads'),
                        subtitle: const Text('View your pending, approved, and rejected submissions'),
                        onTap: () => context.push('/my-uploads'),
                      ),
                      const Divider(),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Text('App Settings', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      // ── Theme Toggle ──────────────────────────────────────
                      _ThemeToggleTile(),
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: const Text('Change Password'),
                        onTap: () => showDialog(
                          context: context,
                          builder: (_) => const _ChangePasswordDialog(),
                        ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.support_agent),
                        title: const Text('Contact Support'),
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            builder: (context) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.email),
                                    title: const Text('Email Support'),
                                    subtitle: const Text('johnsonsaimon111@gmail.com'),
                                    onTap: () {
                                      Navigator.pop(context);
                                      launchUrl(Uri.parse('mailto:johnsonsaimon111@gmail.com'));
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.chat),
                                    title: const Text('WhatsApp'),
                                    subtitle: const Text('Chat with us on WhatsApp'),
                                    onTap: () {
                                      Navigator.pop(context);
                                      launchUrl(Uri.parse('https://wa.link/9zmadx'), mode: LaunchMode.externalApplication);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
                        onPressed: () async {
                          await ref.read(authServiceProvider).signOut();
                          if (context.mounted) context.go('/auth');
                        },
                        icon: const Icon(Icons.logout),
                        label: const Text('Logout'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeToggleTile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return ListTile(
      leading: const Icon(Icons.brightness_6_outlined),
      title: const Text('App Theme'),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
              value: ThemeMode.light,
              icon: Icon(Icons.light_mode),
              label: Text('Light'),
            ),
            ButtonSegment(
              value: ThemeMode.system,
              icon: Icon(Icons.auto_mode),
              label: Text('System'),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              icon: Icon(Icons.dark_mode),
              label: Text('Dark'),
            ),
          ],
          selected: {themeMode},
          onSelectionChanged: (Set<ThemeMode> newSelection) {
            ref.read(themeModeProvider.notifier).state = newSelection.first;
          },
          style: SegmentedButton.styleFrom(
            textStyle: const TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
  }
}

// ─── Change Password Dialog ───────────────────────────────────────────────────
class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateNewPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter a new password';
    if (value.length < 8) return 'At least 8 characters required';
    if (!value.contains(RegExp(r'[A-Z]'))) return 'Include at least one uppercase letter';
    if (!value.contains(RegExp(r'[0-9]'))) return 'Include at least one number';
    if (!value.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]'))) return 'Include at least one special character';
    return null;
  }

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

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _errorMessage = null; });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.email == null) {
        setState(() => _errorMessage = 'No signed-in user found.');
        return;
      }

      // Re-authenticate with current password before changing
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _currentPasswordController.text,
      );
      await user.reauthenticateWithCredential(credential);

      // Update to the new password
      await user.updatePassword(_newPasswordController.text);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password changed successfully!'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          _errorMessage = 'Current password is incorrect.';
        } else {
          _errorMessage = e.message ?? 'An error occurred. Please try again.';
        }
      });
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.lock_outline),
          SizedBox(width: 8),
          Text('Change Password'),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Current password
              TextFormField(
                controller: _currentPasswordController,
                obscureText: _obscureCurrent,
                decoration: InputDecoration(
                  labelText: 'Current password',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureCurrent ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                  ),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Enter your current password' : null,
              ),
              const SizedBox(height: 16),
              // New password
              TextFormField(
                controller: _newPasswordController,
                obscureText: _obscureNew,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'New password',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                  ),
                ),
                validator: _validateNewPassword,
              ),
              // Strength indicator
              if (_newPasswordController.text.isNotEmpty) ...[  
                const SizedBox(height: 6),
                Builder(builder: (context) {
                  final (progress, label, color) = _passwordStrength(_newPasswordController.text);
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
                      Text('Strength: $label', style: TextStyle(fontSize: 12, color: color)),
                    ],
                  );
                }),
              ],
              const SizedBox(height: 16),
              // Confirm new password
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  labelText: 'Confirm new password',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.check_circle_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Confirm your new password';
                  if (v != _newPasswordController.text) return 'Passwords do not match';
                  return null;
                },
              ),
              if (_errorMessage != null) ...[  
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _loading ? null : _changePassword,
          child: _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Update Password'),
        ),
      ],
    );
  }
}
