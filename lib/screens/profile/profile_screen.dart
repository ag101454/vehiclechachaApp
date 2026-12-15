import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../auth/user_auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _showAdminLoginSheet(AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (bottomSheetContext) { // <-- Renamed to bottomSheetContext
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                  left: 24, right: 24, top: 32,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.yellow.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.admin_panel_settings, size: 40, color: AppColors.yellow),
                      ),
                      const SizedBox(height: 16),
                      const Text('Admin Access', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _emailCtrl,
                        decoration: InputDecoration(
                          labelText: 'Admin Email',
                          prefixIcon: const Icon(Icons.email),
                          filled: true, fillColor: AppColors.background,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                        validator: (v) => !v!.contains('@') ? 'Enter a valid email' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          filled: true, fillColor: AppColors.background,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setModalState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => v!.length < 4 ? 'Password required' : null,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: auth.loading ? null : () async {
                            if (!_formKey.currentState!.validate()) return;

                            try {
                              await auth.login(_emailCtrl.text.trim(), _passCtrl.text.trim());
                              if (bottomSheetContext.mounted) {
                                Navigator.pop(bottomSheetContext); // Closes the bottom sheet
                                ScaffoldMessenger.of(bottomSheetContext).showSnackBar(
                                  const SnackBar(content: Text('Welcome back, Admin!'), backgroundColor: AppColors.success),
                                );
                              }
                            } catch (e) {
                              if (bottomSheetContext.mounted) {
                                ScaffoldMessenger.of(bottomSheetContext).showSnackBar(
                                  SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.yellow,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: auth.loading
                              ? const CircularProgressIndicator(color: Colors.black)
                              : const Text('Login as Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              );
            }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = context.watch<UserProvider>();

    if (auth.isAdmin) {
      return _buildAdminView(auth);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ResponsiveContent(
        child: user.isLoggedIn ? _buildUserDashboard(user) : _buildGuestView(auth),
      ),
    );
  }

  // ── USER DASHBOARD (Fully Responsive & Interactive) ──
  Widget _buildUserDashboard(UserProvider user) {
    final rank = _getUserRank(user.points);

    return CustomScrollView(
      slivers: [
        // Dynamic, non-clipping Header
        SliverToBoxAdapter(
          child: Container(
            height: 240, // Increased height to prevent clipping
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.yellow.withValues(alpha: 0.15), AppColors.background],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 20, right: -30,
                  child: Icon(Icons.directions_car, size: 220, color: Colors.white.withValues(alpha: 0.03)),
                ),
                Positioned(
                  bottom: 20,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.background, width: 4),
                            boxShadow: [BoxShadow(color: AppColors.yellow.withValues(alpha: 0.3), blurRadius: 20, spreadRadius: 2)]
                        ),
                        child: CircleAvatar(
                          radius: 55,
                          backgroundColor: AppColors.yellow,
                          child: Text(
                              (user.displayName ?? 'U')[0].toUpperCase(),
                              style: const TextStyle(fontSize: 45, color: Colors.black, fontWeight: FontWeight.w900)
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(user.displayName ?? 'User', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.yellow.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.yellow.withValues(alpha: 0.3)),
                        ),
                        child: Text(rank, style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        SliverPadding(
          padding: const EdgeInsets.all(24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Responsive Grid for Stats
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 400;
                  return Row(
                    children: [
                      Expanded(child: _buildStatCard('Points', '${user.points}', Icons.stars)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildStatCard('Reviews', '${user.reviewCount}', Icons.rate_review)),
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),

              // Progress Bar
              if (user.points < 100) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Next Rank: Chacha Guru 🏆', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('${100 - user.points} pts left', style: const TextStyle(color: AppColors.yellow, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: user.points / 100,
                          backgroundColor: AppColors.background,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.yellow),
                          minHeight: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
              ],

              // Interactive Achievements
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Achievements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 100,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildBadge(Icons.star, 'First Review', 'Write your first review to unlock.', user.reviewCount >= 1),
                    _buildBadge(Icons.local_fire_department, '5 Reviews', 'Write 5 reviews to unlock.', user.reviewCount >= 5),
                    _buildBadge(Icons.verified, 'Verified User', 'You are a verified member.', user.reviewCount >= 0),
                    _buildBadge(Icons.emoji_events, 'Top 10', 'Reach 100 points to unlock.', user.points >= 100),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              _buildActionTile(Icons.logout, 'Logout', AppColors.danger, () => user.logout()),
              const SizedBox(height: 60),
            ]),
          ),
        ),
      ],
    );
  }

  // ── INTERACTIVE STAT CARD ──
  Widget _buildStatCard(String title, String value, IconData icon) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('You have $value $title!')),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.yellow, size: 28),
            const SizedBox(height: 16),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  // ── INTERACTIVE BADGE (Dynamic Locked/Unlocked) ──
  Widget _buildBadge(IconData icon, String label, String description, bool isUnlocked) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.card,
            title: Row(
              children: [
                Icon(icon, color: isUnlocked ? AppColors.yellow : AppColors.textMuted),
                const SizedBox(width: 8),
                Text(label),
              ],
            ),
            content: Text(description),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            ],
          ),
        );
      },
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUnlocked ? AppColors.card : AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isUnlocked ? AppColors.yellow.withValues(alpha: 0.5) : AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isUnlocked ? AppColors.yellow : AppColors.textMuted, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(color: isUnlocked ? AppColors.textPrimary : AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // ── HELPERS ──
  Widget _buildAdminView(AuthProvider auth) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Settings')),
      body: ResponsiveContent(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 20),
            const Center(
              child: CircleAvatar(
                radius: 60,
                backgroundColor: AppColors.yellow,
                child: Icon(Icons.admin_panel_settings, size: 60, color: Colors.black),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(auth.name ?? 'Administrator', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text('VEHICLECHACHA SUPER ADMIN', style: TextStyle(color: AppColors.yellow, fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 48),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildAdminRow(Icons.security, 'Role', 'Super Admin'),
                  const Divider(height: 32, color: AppColors.border),
                  _buildAdminRow(Icons.verified_user, 'Access Level', 'Full Control'),
                ],
              ),
            ),
            const SizedBox(height: 48),
            _buildActionTile(Icons.logout, 'Logout securely', AppColors.danger, () => auth.logout()),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestView(AuthProvider auth) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 140, height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [AppColors.yellow.withValues(alpha: 0.2), Colors.transparent]),
                  ),
                ),
                const Icon(Icons.support_agent, size: 80, color: AppColors.yellow),
              ],
            ),
            const SizedBox(height: 32),
            const Text('Meet Your Chacha', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            const Text(
              'Sign in to unlock your profile, earn Chacha Points, and get the best car advice in Pakistan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserAuthScreen())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.yellow,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 8,
                  shadowColor: AppColors.yellow.withValues(alpha: 0.4),
                ),
                child: const Text('Login / Register', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 48),
            TextButton(
              onPressed: () => _showAdminLoginSheet(auth),
              child: const Text('Admin Access', style: TextStyle(color: AppColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }

  String _getUserRank(int points) {
    if (points >= 100) return 'Chacha Guru 🏆';
    if (points >= 50) return 'Car Expert 🚗';
    if (points >= 20) return 'Enthusiast ⚡';
    return 'Newbie Explorer 🌱';
  }

  Widget _buildActionTile(IconData icon, String title, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Icon(icon, color: color),
        title: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
        onTap: onTap,
      ),
    );
  }

  Widget _buildAdminRow(IconData icon, String title, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.yellow, size: 20),
        const SizedBox(width: 16),
        Text(title, style: const TextStyle(color: AppColors.textMuted)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}