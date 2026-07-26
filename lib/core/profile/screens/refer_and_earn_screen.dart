import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/profile/controller/referral_controller.dart';
import 'package:share_plus/share_plus.dart';

class ReferAndEarnScreen extends StatelessWidget {
  const ReferAndEarnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authController = Get.find<AuthController>();
    final referralController = Get.put(ReferralController());

    return Scaffold(
      backgroundColor: isDark
          ? theme.scaffoldBackgroundColor
          : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: theme.colorScheme.onSurface,
            size: 20,
          ),
        ),
        title: Text(
          'Refer & Earn',
          style: header3.copyWith(color: theme.colorScheme.onSurface),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => referralController.fetchDashboard(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Obx(() {
        if (referralController.isLoading.value &&
            referralController.dashboard.value == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = referralController.dashboard.value;
        final referCode =
            data?.referralCode ??
            authController.user.value?.referCode ??
            'MEROWISH_DB';

        return RefreshIndicator(
          onRefresh: () => referralController.fetchDashboard(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                // 1. Badge & Hero
                FadeInDown(
                  duration: const Duration(milliseconds: 600),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: ThemeColor.indigo500.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              FontAwesomeIcons.gift,
                              size: 14,
                              color: ThemeColor.indigo500,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Refer & Earn',
                              style: header8.copyWith(
                                color: ThemeColor.indigo500,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Invite Friends,Get Free Membership!',
                        textAlign: TextAlign.center,
                        style: header3.copyWith(
                          foreground: Paint()
                            ..shader =
                                const LinearGradient(
                                  colors: [
                                    ThemeColor.indigo600,
                                    Color(0xFF8B5CF6),
                                  ],
                                ).createShader(
                                  const Rect.fromLTWH(0.0, 0.0, 200.0, 70.0),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        data?.milestoneMessage ??
                            'Share your unique code. When they make their first order, you move closer to a FREE Silver Membership (3 months).',
                        textAlign: TextAlign.center,
                        style: header6.copyWith(
                          color: ThemeColor.slate500,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // 2. Referral Code Card
                FadeInUp(
                  duration: const Duration(milliseconds: 600),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Your Referral Code',
                          style: header6.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: ThemeColor.indigo500.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: ThemeColor.indigo500.withOpacity(0.1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: SelectableText(
                                  referCode,
                                  style: header5.copyWith(
                                    color: ThemeColor.indigo500,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Clipboard.setData(
                                    ClipboardData(text: referCode),
                                  ).then((_) {
                                    Get.snackbar(
                                      'Code Copied!',
                                      'Referral code copied to your clipboard.',
                                      snackPosition: SnackPosition.BOTTOM,
                                      backgroundColor: isDark
                                          ? const Color(0xFF1E293B)
                                          : Colors.white,
                                      colorText: isDark
                                          ? Colors.white
                                          : const Color(0xFF1F2937),
                                      margin: const EdgeInsets.all(20),
                                      duration: const Duration(seconds: 2),
                                      icon: const Icon(
                                        Icons.check_circle_rounded,
                                        color: Colors.green,
                                      ),
                                      boxShadows: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    );
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ThemeColor.indigo500,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: ThemeColor.indigo500.withOpacity(
                                          0.3,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.copy_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Copy',
                                        style: header8.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'Share your secret link with friends:',
                          style: header8.copyWith(
                            color: ThemeColor.slate400,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          alignment: WrapAlignment.start,
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _buildSocialIcon(
                              FontAwesomeIcons.instagram,
                              const Color(0xFFE4405F),
                              onTap: () => _shareReferral(
                                data?.referralLink ?? '',
                                referCode,
                              ),
                            ),
                            _buildSocialIcon(
                              FontAwesomeIcons.tiktok,
                              Colors.black,
                              onTap: () => _shareReferral(
                                data?.referralLink ?? '',
                                referCode,
                              ),
                            ),
                            _buildSocialIcon(
                              FontAwesomeIcons.facebook,
                              const Color(0xFF1877F2),
                              onTap: () => _shareReferral(
                                data?.referralLink ?? '',
                                referCode,
                              ),
                            ),
                            _buildSocialIcon(
                              FontAwesomeIcons.facebookMessenger,
                              const Color(0xFF0084FF),
                              onTap: () => _shareReferral(
                                data?.referralLink ?? '',
                                referCode,
                              ),
                            ),
                            _buildSocialIcon(
                              FontAwesomeIcons.snapchat,
                              const Color(0xFFFFFC00),
                              iconColor: Colors.black,
                              onTap: () => _shareReferral(
                                data?.referralLink ?? '',
                                referCode,
                              ),
                            ),
                            _buildSocialIcon(
                              Icons.share_rounded,
                              ThemeColor.indigo500,
                              onTap: () => _shareReferral(
                                data?.referralLink ?? '',
                                referCode,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // 3. Stats Row
                FadeInUp(
                  duration: const Duration(milliseconds: 700),
                  child: Row(
                    children: [
                      _buildStatCard(
                        'Total Referrals',
                        (data?.totalReferrals ?? 0).toString(),
                        FontAwesomeIcons.users,
                        ThemeColor.indigo500,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'Successful',
                        (data?.successfulReferrals ?? 0).toString(),
                        FontAwesomeIcons.circleCheck,
                        Colors.green,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'Pending',
                        (data?.pendingReferrals ?? 0).toString(),
                        FontAwesomeIcons.hourglassHalf,
                        Colors.amber,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // 4. Progress Tracking Card
                FadeInUp(
                  duration: const Duration(milliseconds: 800),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF9FF),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: ThemeColor.indigo500.withOpacity(0.05),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                data?.progressText ??
                                    '\uD83C\uDF81 Free Silver Membership (3 months)',
                                style: header5.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: ThemeColor.slate800,
                                ),
                              ),
                            ),
                            Text(
                              data?.progressCount ?? '0/0',
                              style: header4.copyWith(
                                color: ThemeColor.indigo600,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 12,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: ThemeColor.slate100,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (data?.progressPercentage ?? 0) / 100,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    ThemeColor.indigo600,
                                    Color(0xFF8B5CF6),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Refer friends who place their first order to unlock rewards!',
                          style: header7.copyWith(
                            color: ThemeColor.slate600,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (data != null && data.claimableRewards > 0) ...[
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () => referralController.claimReward(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ThemeColor.indigo600,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Claim ${data.claimableRewards} Reward(s)',
                                style: header6.copyWith(color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // 5. Membership Benefits Card
                FadeInUp(
                  duration: const Duration(milliseconds: 850),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              FontAwesomeIcons.crown,
                              color: Colors.orange,
                              size: 24,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                '3-Month Silver Membership \u2013 What\'s Included',
                                style: header4.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: ThemeColor.slate800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        _buildIncludedItem(
                          '\uD83D\uDE9A Express & Priority Delivery',
                        ),
                        _buildIncludedItem(
                          '\uD83D\uDCE6 Warehouse Address for India Imports',
                        ),
                        _buildIncludedItem(
                          '\uD83D\uDCE6 Free Home Delivery on all orders',
                        ),
                        _buildIncludedItem(
                          '\u26CF\uFE0F Access to Self Order System',
                        ),
                        _buildIncludedItem(
                          '\uD83D\uDCCB 24/7 Priority Customer Support',
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Valid for 3 months from activation. Upgrade anytime to Gold/Diamond for even more savings!',
                          style: header8.copyWith(
                            color: ThemeColor.slate400,
                            fontStyle: FontStyle.italic,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // 6. Referrals List
                FadeInUp(
                  duration: const Duration(milliseconds: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Referrals',
                        style: header3.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (data?.rows.isEmpty ?? true)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              'No referrals yet. Share your code to get started!',
                              style: header7.copyWith(
                                color: ThemeColor.slate400,
                              ),
                            ),
                          ),
                        )
                      else
                        ...data!.rows.map(
                          (row) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildReferralLogCard(
                              row.name,
                              row.email,
                              row.status,
                              row.status.toLowerCase().contains('confirmed') ||
                                      row.status.toLowerCase().contains(
                                        'success',
                                      )
                                  ? Colors.green
                                  : Colors.amber,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          '* When a referred friend places their first order, it will\nautomatically count toward your progress.',
                          textAlign: TextAlign.center,
                          style: header8.copyWith(
                            color: ThemeColor.slate400,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // 7. How It Works
                FadeInUp(
                  duration: const Duration(milliseconds: 1000),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 40,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(36),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          'How It Works',
                          style: header2.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: ThemeColor.slate800,
                          ),
                        ),
                        const SizedBox(height: 40),
                        _buildStep(Icons.share_rounded, '1. Share your code'),
                        const SizedBox(height: 32),
                        _buildStep(
                          Icons.person_add_rounded,
                          '2. Friend signs up & orders',
                        ),
                        const SizedBox(height: 32),
                        _buildStep(
                          FontAwesomeIcons.gift,
                          '3. You earn progress \u2192 Free Membership',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 120),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildIncludedItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF10B981),
            size: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: header6.copyWith(
                color: ThemeColor.slate700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, color: ThemeColor.indigo500, size: 28),
        const SizedBox(height: 12),
        Text(
          text,
          style: header5.copyWith(
            color: ThemeColor.slate700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  void _shareReferral(String link, String code) {
    final message =
        'Hey! Join me on Merowish and get amazing rewards. Use my referral code: $code\n\nSign up here: $link';
    Share.share(message);
  }

  Widget _buildSocialIcon(
    IconData icon,
    Color color, {
    Color iconColor = Colors.white,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 37,
        height: 37,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(child: Icon(icon, color: iconColor, size: 18)),
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withOpacity(0.1)),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 12),
            Text(
              value,
              style: header2.copyWith(color: ThemeColor.slate800, fontSize: 24),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: header8.copyWith(color: ThemeColor.slate500, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReferralLogCard(
    String name,
    String email,
    String status,
    Color statusColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ThemeColor.slate100),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: ThemeColor.slate100,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                name[0],
                style: header4.copyWith(
                  color: ThemeColor.indigo500,
                  fontWeight: FontWeight.bold,
                ),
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
                  style: header6.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  email,
                  style: header8.copyWith(color: ThemeColor.slate400),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              status,
              style: header8.copyWith(
                color: statusColor,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
