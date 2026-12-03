import 'package:flutter/material.dart';
import 'package:mse_market_connect/core/services/profile_service.dart';
import 'package:mse_market_connect/core/services/subscription_service.dart';
import 'package:mse_market_connect/core/theme/app_theme.dart';
import 'package:mse_market_connect/core/theme/theme_mode_controller.dart';
import 'package:mse_market_connect/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:mse_market_connect/features/admin/presentation/manage_ads_screen.dart';
import 'package:mse_market_connect/features/profile/presentation/change_password_screen.dart';
import 'package:mse_market_connect/features/profile/presentation/edit_profile_screen.dart';
import 'package:mse_market_connect/features/profile/presentation/kyc_status_screen.dart';
import 'package:mse_market_connect/features/profile/presentation/upgrade_screen.dart';
import 'package:mse_market_connect/shared/models/profile_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService();
  final SubscriptionService _subscriptionService = SubscriptionService();
  ProfileModel? _profile;
  bool _isPremium = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final p = await _profileService.getCurrentProfile();
    final sub = await _subscriptionService.getOrCreateMySubscription();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _isPremium = sub.isPremium;
      _loading = false;
    });
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
            'This action is irreversible. All your data and portfolio records will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.lossColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        await Supabase.instance.client.from('profiles').delete().eq('id', user.id);
        await Supabase.instance.client.auth.admin.deleteUser(user.id);
        await Supabase.instance.client.auth.signOut();
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  void _showContactSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Contact Support',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Reach our support team in Lilongwe directly via WhatsApp, Phone, or Email.',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              const SizedBox(height: 18),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                tileColor: Colors.green.withValues(alpha: 0.1),
                leading: const Icon(Icons.chat_bubble_outline, color: Colors.green, size: 28),
                title: const Text('WhatsApp Us', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('+265 885 472 861'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse('https://wa.me/265885472861');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                tileColor: AppTheme.primaryColor.withValues(alpha: 0.08),
                leading: const Icon(Icons.phone_outlined, color: AppTheme.primaryColor, size: 28),
                title: const Text('Call Direct', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('+265 885 472 861'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse('tel:+265885472861');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  }
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                tileColor: Colors.grey.withValues(alpha: 0.08),
                leading: const Icon(Icons.email_outlined, color: Colors.grey, size: 28),
                title: const Text('Email Support', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('premiumrays01@gmail.com'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse('mailto:premiumrays01@gmail.com?subject=MSE%20Support');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  void _showLegalSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Legal & Privacy Terms',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              const Text(
                'Terms of Service',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                'MSE Market Connect provides market information, simulated portfolio management, and order routing tools for Malawi Stock Exchange securities. By using this service, you acknowledge that financial markets involve risk and past performance does not guarantee future results.',
                style: TextStyle(color: Colors.grey[700], height: 1.4),
              ),
              const SizedBox(height: 16),
              const Text(
                'Privacy Policy & KYC',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                'We respect your privacy. KYC documents, identification numbers, and contact details are securely transmitted to Supabase encrypted storage and are used strictly for investor verification in compliance with Malawian regulatory standards.',
                style: TextStyle(color: Colors.grey[700], height: 1.4),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('I Understand'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _profile?.role.toLowerCase() == 'admin';

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                children: [
                  _ProfileHeader(profile: _profile),
                  const SizedBox(height: 18),
                  _StatsRow(isPremium: _isPremium),
                  const SizedBox(height: 22),

                  // ─── ADMIN CONSOLE (ONLY VISIBLE TO ADMINS) ───
                  if (isAdmin) ...[
                    Row(
                      children: [
                        const Icon(Icons.admin_panel_settings, color: Color(0xFF1565C0), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Admin Console',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1565C0),
                                letterSpacing: 0.5,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _FeatureTile(
                      icon: Icons.campaign_rounded,
                      title: 'Manage Advertisements',
                      subtitle: 'Upload banner ads, edit links & toggle active status',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ManageAdsScreen()),
                      ),
                    ),
                    _FeatureTile(
                      icon: Icons.dashboard_customize_outlined,
                      title: 'Full Admin Dashboard',
                      subtitle: 'Price sync, KYC approvals & subscriptions',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
                      ),
                    ),
                    const Divider(height: 28),
                  ],

                  // ─── ACCOUNT SETTINGS (FOR ALL USERS) ───
                  Text(
                    'Account Settings',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 8),
                  _FeatureTile(
                    icon: Icons.person_outline,
                    title: 'Edit Profile',
                    subtitle: 'Name, email, phone number',
                    onTap: () async {
                      if (_profile == null) return;
                      final changed = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => EditProfileScreen(profile: _profile!),
                        ),
                      );
                      if (changed == true) _loadProfile();
                    },
                  ),
                  _FeatureTile(
                    icon: Icons.lock_outline,
                    title: 'Change Password',
                    subtitle: 'Update your login password',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                    ),
                  ),
                  _FeatureTile(
                    icon: Icons.verified_user_outlined,
                    title: 'KYC Verification',
                    subtitle: 'National ID and investor verification',
                    onTap: () async {
                      if (_profile == null) return;
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => KycStatusScreen(profile: _profile!),
                        ),
                      );
                      _loadProfile();
                    },
                  ),
                  const Divider(height: 28),

                  // ─── SUBSCRIPTION ───
                  Text(
                    'Subscription',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 8),
                  _FeatureTile(
                    icon: Icons.workspace_premium_outlined,
                    title: _isPremium ? 'Manage Subscription' : 'Upgrade to Premium',
                    subtitle: _isPremium
                        ? 'Premium plan active'
                        : 'Unlock unlimited alerts & ad-free trading',
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const UpgradeScreen()),
                      );
                      _loadProfile();
                    },
                  ),
                  const Divider(height: 28),

                  // ─── APPEARANCE ───
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: ThemeModeController.themeMode,
                    builder: (context, currentMode, _) {
                      final isDark = currentMode == ThemeMode.dark;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                          secondary: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(isDark ? 'Dark theme enabled' : 'Light theme enabled'),
                          value: isDark,
                          onChanged: (val) {
                            ThemeModeController.setThemeMode(
                              val ? ThemeMode.dark : ThemeMode.light,
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const Divider(height: 28),

                  // ─── HELP & LEGAL ───
                  Text(
                    'Help & Legal',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 8),
                  _FeatureTile(
                    icon: Icons.support_agent_rounded,
                    title: 'Contact Support',
                    subtitle: 'WhatsApp, phone call, or email',
                    onTap: _showContactSheet,
                  ),
                  _FeatureTile(
                    icon: Icons.description_outlined,
                    title: 'Terms of Service & Privacy',
                    subtitle: 'Policies and compliance details',
                    onTap: _showLegalSheet,
                  ),
                  const SizedBox(height: 28),

                  // ─── ACCOUNT ACTIONS ───
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Supabase.instance.client.auth.signOut();
                        if (!mounted) return;
                        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign Out'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _deleteAccount,
                      icon: const Icon(Icons.delete_forever, color: AppTheme.lossColor, size: 20),
                      label: const Text(
                        'Delete Account',
                        style: TextStyle(color: AppTheme.lossColor, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final ProfileModel? profile;
  const _ProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    final name = profile?.fullName ?? 'Investor';
    final email = profile?.email ?? '';
    final role = (profile?.role ?? 'investor').toUpperCase();
    final kyc = profile?.kycStatus ?? 'pending';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    email,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _RoleBadge(label: role),
                      const SizedBox(width: 8),
                      _KYCStatusBadge(status: kyc),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String label;
  const _RoleBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final isAdmin = label.toUpperCase() == 'ADMIN';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAdmin ? Colors.amber.withValues(alpha: 0.2) : AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAdmin ? Colors.amber[800]! : AppTheme.primaryColor.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isAdmin ? Colors.amber[900] : AppTheme.primaryColor,
        ),
      ),
    );
  }
}

class _KYCStatusBadge extends StatelessWidget {
  final String status;
  const _KYCStatusBadge({required this.status});

  Color _color(String s) {
    switch (s.toLowerCase()) {
      case 'approved':
        return AppTheme.gainColor;
      case 'rejected':
        return AppTheme.lossColor;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color(status).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color(status).withValues(alpha: 0.4)),
      ),
      child: Text(
        'KYC ${status.toUpperCase()}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: _color(status),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final bool isPremium;
  const _StatsRow({required this.isPremium});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            title: 'Plan',
            value: isPremium ? 'Premium' : 'Free',
            icon: Icons.workspace_premium,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: _StatCard(
            title: 'Market',
            value: 'MSE Live',
            icon: Icons.show_chart,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: _StatCard(
            title: 'Security',
            value: '256-bit',
            icon: Icons.shield_outlined,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryColor,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                    fontSize: 11,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.primaryColor),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: onTap,
      ),
    );
  }
}
