import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/language_manager.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/utils/responsive.dart';
import 'widgets/aurora_particle_background.dart';
import 'widgets/interactive_glass_card.dart';
import 'widgets/interactive_try_live_widget.dart';
import 'widgets/shimmer_cta_button.dart';
import '../../../shared/widgets/pulsing_badge.dart';
import '../../../shared/widgets/language_dropdown_button.dart';
import '../../../shared/widgets/theme_switcher.dart';
import '../../../shared/widgets/app_brand_logo.dart';
import '../feedback/widgets/feedback_dialog.dart';

class LandingPage extends StatefulWidget {
  final VoidCallback onSignInPressed;

  const LandingPage({super.key, required this.onSignInPressed});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with SingleTickerProviderStateMixin {
  final GlobalKey _sandboxKey = GlobalKey();
  final GlobalKey _featuresKey = GlobalKey();

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  void _scrollToSection(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    ));

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    final isDesktop = Responsive.isDesktop(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: AuroraParticleBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Floating Glass Navigation Bar
              _buildNavbar(context),

              // Scrollable SaaS Showcase Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        children: [
                          const SizedBox(height: 16),

                          // Hero Section
                          _buildHeroSection(context, isDesktop),

                          const SizedBox(height: 24),

                          // "Try It Live" Mini-Sandbox Interactive Widget
                          ResponsiveContainer(
                            key: _sandboxKey,
                            maxWidth: 1000,
                            padding: EdgeInsets.symmetric(
                              horizontal: Responsive.isMobile(context) ? 12 : 24,
                            ),
                            child: InteractiveTryLiveWidget(
                              onStartPlanning: widget.onSignInPressed,
                            ),
                          ),

                          SizedBox(height: isDesktop ? 64 : 44),

                          // 3D Tilt Feature Showcase Cards
                          KeyedSubtree(
                            key: _featuresKey,
                            child: _buildFeatureShowcase(context, isDesktop),
                          ),

                          SizedBox(height: isDesktop ? 64 : 44),

                          // Bottom Call to Action Banner
                          _buildBottomCta(context),

                          const SizedBox(height: 48),

                          // Footer
                          _buildFooter(context),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavbar(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = Responsive.isMobile(context);
    final isVeryNarrow = screenWidth < 400;
    final showFeedbackText = screenWidth >= 600;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? (isVeryNarrow ? 10 : 16) : 24,
        vertical: isMobile ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surface.withValues(alpha: 0.88)
            : colorScheme.surface.withValues(alpha: 0.94),
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: Responsive.defaultMaxContentWidth,
          ),
          child: Row(
            children: [
              // Brand Logo & Title
              Expanded(
                child: Row(
                  children: [
                    AppBrandLogo(size: isVeryNarrow ? 26 : 34),
                    SizedBox(width: isVeryNarrow ? 6 : 12),
                    Flexible(
                      child: Text(
                        LocaleKeys.appName.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isVeryNarrow ? 14 : 16,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Feedback Button (footer retains full access on ultra-narrow widths)
              if (showFeedbackText)
                TextButton.icon(
                  onPressed: () => FeedbackDialog.show(context),
                  icon: Icon(
                    Icons.rate_review_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  label: Text(
                    LocaleKeys.feedbackTitle.tr(),
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else if (!isVeryNarrow)
                IconButton(
                  onPressed: () => FeedbackDialog.show(context),
                  tooltip: LocaleKeys.feedbackTitle.tr(),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.rate_review_outlined,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              SizedBox(width: isVeryNarrow ? 4 : 8),

              // Language Selector shifted left beside Theme Switcher
              LanguageDropdownButton(
                compact: screenWidth < 380,
                showChevron: screenWidth >= 440,
                padding: isVeryNarrow
                    ? const EdgeInsets.symmetric(horizontal: 7, vertical: 6)
                    : null,
              ),

              SizedBox(width: isVeryNarrow ? 4 : 8),

              // Vertically stacked 3-Mode Theme Switcher (Auto / Light / Dark)
              const ThemeSwitcher(stacked: true),

              SizedBox(width: isVeryNarrow ? 5 : 10),

              // Sign In CTA Button
              ElevatedButton.icon(
                onPressed: widget.onSignInPressed,
                icon: Icon(Icons.login_rounded, size: isVeryNarrow ? 14 : 16),
                label: Text(
                  LocaleKeys.signIn.tr(),
                  style: TextStyle(
                    fontSize: isVeryNarrow ? 12 : 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: EdgeInsets.symmetric(
                    horizontal: isVeryNarrow ? 9 : 16,
                    vertical: isVeryNarrow ? 8 : 10,
                  ),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSection(BuildContext context, bool isDesktop) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = Responsive.isMobile(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: const BoxConstraints(maxWidth: 960),
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 32,
        vertical: isDesktop ? 36 : 24,
      ),
      child: Column(
        children: [
          // Glowing Badge Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4)),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome_rounded, color: colorScheme.primary, size: 14),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    LocaleKeys.landingHeroBadge.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Main Headline with Gradient Shimmer
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: isDark
                  ? [
                      colorScheme.onSurface,
                      Colors.white,
                      colorScheme.primary.withValues(alpha: 0.9),
                    ]
                  : [
                      colorScheme.onSurface,
                      colorScheme.primary,
                      colorScheme.secondary,
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: Text(
              LocaleKeys.landingHeroTitle.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isDesktop ? 44 : (screenWidth < 380 ? 26 : 30),
                fontWeight: FontWeight.w900,
                height: 1.2,
                color: Colors.white,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Subtitle / Mission statement
          Container(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Text(
              LocaleKeys.landingHeroSubtitle.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isDesktop ? 16 : 14,
                height: 1.6,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Primary Shimmer CTA Buttons
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              ShimmerCtaButton(
                onPressed: widget.onSignInPressed,
                label: LocaleKeys.landingGetStarted.tr(),
                icon: Icons.rocket_launch_rounded,
                primaryColor: AppColors.primaryGreen,
                textColor: Colors.black,
              ),
              OutlinedButton.icon(
                onPressed: widget.onSignInPressed,
                icon: const Icon(Icons.account_circle_outlined, size: 18),
                label: Text(
                  LocaleKeys.signIn.tr(),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  side: BorderSide(color: colorScheme.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureShowcase(BuildContext context, bool isDesktop) {
    final colorScheme = Theme.of(context).colorScheme;
    final features = [
      _FeatureData(
        icon: Icons.calendar_month_rounded,
        color: colorScheme.primary,
        titleKey: LocaleKeys.landingFeaturePlanningTitle,
        descKey: LocaleKeys.landingFeaturePlanningDesc,
      ),
      _FeatureData(
        icon: Icons.insights_rounded,
        color: colorScheme.secondary,
        titleKey: LocaleKeys.landingFeatureDashboardTitle,
        descKey: LocaleKeys.landingFeatureDashboardDesc,
      ),
      _FeatureData(
        icon: Icons.timer_rounded,
        color: AppColors.accentAmber,
        titleKey: LocaleKeys.landingFeaturePomodoroTitle,
        descKey: LocaleKeys.landingFeaturePomodoroDesc,
      ),
      _FeatureData(
        icon: Icons.cloud_sync_rounded,
        color: AppColors.accentIndigo,
        titleKey: LocaleKeys.landingFeatureSyncTitle,
        descKey: LocaleKeys.landingFeatureSyncDesc,
      ),
    ];

    final isMobile = Responsive.isMobile(context);

    return ResponsiveContainer(
      maxWidth: Responsive.defaultMaxContentWidth,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = Responsive.featureColumnsForWidth(constraints.maxWidth);
          if (cols == 1) {
            return Column(
              children: features
                  .map((f) => Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: _buildFeatureCard(context, f),
                      ))
                  .toList(),
            );
          }

          const spacing = 22.0;
          final cardWidth =
              (constraints.maxWidth - (spacing * (cols - 1))) / cols;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: features
                .map(
                  (f) => SizedBox(
                    width: cardWidth,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: cols == 4 ? 228 : 196,
                      ),
                      child: _buildFeatureCard(context, f),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildFeatureCard(BuildContext context, _FeatureData feature) {
    final colorScheme = Theme.of(context).colorScheme;
    return InteractiveGlassCard(
      accentColor: feature.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PulsingBadge(
            glowColor: feature.color,
            maxScale: 1.05,
            duration: const Duration(milliseconds: 2400),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: feature.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: feature.color.withValues(alpha: 0.35)),
              ),
              child: Icon(feature.icon, color: feature.color, size: 26),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            feature.titleKey.tr(),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            feature.descKey.tr(),
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomCta(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: const BoxConstraints(maxWidth: 880),
      margin: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24),
      padding: EdgeInsets.all(isMobile ? 24 : 36),
      decoration: BoxDecoration(
        color: isDark ? null : colorScheme.surface,
        gradient: LinearGradient(
          colors: [
            colorScheme.primary.withValues(alpha: isDark ? 0.16 : 0.08),
            colorScheme.secondary.withValues(alpha: isDark ? 0.16 : 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: isDark ? 0.15 : 0.08),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colorScheme.secondary.withValues(alpha: 0.2),
            ),
            child: Icon(Icons.verified_user_rounded, color: colorScheme.secondary, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            LocaleKeys.landingHeroTitle.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isMobile ? 19 : 22,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 22),
          ShimmerCtaButton(
            onPressed: widget.onSignInPressed,
            label: LocaleKeys.landingStartFreeCta.tr(),
            icon: Icons.rocket_launch_rounded,
            primaryColor: colorScheme.primary,
            textColor: colorScheme.onPrimary,
            fontSize: 16,
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.4)),
        ),
        title: Row(
          children: [
            Icon(Icons.shield_outlined, color: colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LocaleKeys.footerPrivacy.tr(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          LocaleKeys.footerPrivacyDesc.tr(),
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              LocaleKeys.ok.tr(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showSupportContactDialog(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colorScheme.secondary.withValues(alpha: 0.4)),
        ),
        title: Row(
          children: [
            Icon(Icons.support_agent_rounded, color: colorScheme.secondary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LocaleKeys.footerContactTitle.tr(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildContactDetailRow(
              context: ctx,
              icon: Icons.send_rounded,
              color: colorScheme.primary,
              label: LocaleKeys.footerTelegramSupport.tr(),
              value: '@my_planner_support',
            ),
            const SizedBox(height: 12),
            _buildContactDetailRow(
              context: ctx,
              icon: Icons.email_outlined,
              color: colorScheme.secondary,
              label: LocaleKeys.footerEmailContact.tr(),
              value: 'support@my-planner.uz',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              LocaleKeys.cancel.tr(),
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              FeedbackDialog.show(context);
            },
            icon: const Icon(Icons.rate_review_outlined, size: 16),
            label: Text(
              LocaleKeys.feedbackTitle.tr(),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactDetailRow({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                ),
                SelectableText(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterLink({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color ?? colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: color ?? colorScheme.onSurfaceVariant,
                  fontWeight: color != null ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 760;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final brandColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppBrandLogo(size: 32),
            const SizedBox(width: 10),
            Text(
              LocaleKeys.appName.tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          LocaleKeys.footerTagline.tr(),
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.code_rounded, size: 14, color: colorScheme.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  LocaleKeys.footerCreatedBy.tr(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final linksColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          LocaleKeys.footerQuickLinks.tr(),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        _buildFooterLink(
          context: context,
          icon: Icons.auto_awesome_outlined,
          label: LocaleKeys.footerFeatures.tr(),
          onTap: () => _scrollToSection(_featuresKey),
        ),
        _buildFooterLink(
          context: context,
          icon: Icons.timer_outlined,
          label: LocaleKeys.landingSandboxPomodoro.tr(),
          onTap: () => _scrollToSection(_sandboxKey),
        ),
        _buildFooterLink(
          context: context,
          icon: Icons.shield_outlined,
          label: LocaleKeys.footerPrivacy.tr(),
          onTap: () => _showPrivacyDialog(context),
        ),
      ],
    );

    final supportColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          LocaleKeys.footerContactTitle.tr(),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        _buildFooterLink(
          context: context,
          icon: Icons.send_rounded,
          label: '${LocaleKeys.footerTelegramSupport.tr()} (@my_planner_support)',
          onTap: () => _showSupportContactDialog(context),
        ),
        _buildFooterLink(
          context: context,
          icon: Icons.email_outlined,
          label: '${LocaleKeys.footerEmailContact.tr()} (support@my-planner.uz)',
          onTap: () => _showSupportContactDialog(context),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => FeedbackDialog.show(context),
          icon: const Icon(Icons.rate_review_outlined, size: 16),
          label: Text(
            LocaleKeys.feedbackTitle.tr(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: colorScheme.primary,
            side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surface.withValues(alpha: 0.85)
            : colorScheme.surface,
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant, width: 1.0),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            children: [
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: brandColumn),
                    const SizedBox(width: 32),
                    Expanded(flex: 3, child: linksColumn),
                    const SizedBox(width: 24),
                    Expanded(flex: 4, child: supportColumn),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    brandColumn,
                    const SizedBox(height: 24),
                    linksColumn,
                    const SizedBox(height: 24),
                    supportColumn,
                  ],
                ),
              const SizedBox(height: 28),
              Divider(color: colorScheme.outlineVariant, height: 1),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '© 2026 ${LocaleKeys.appName.tr()}. ${LocaleKeys.footerRights.tr()}',
                      style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                    ),
                    Text(
                      'https://my-planner.uz',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureData {
  final IconData icon;
  final Color color;
  final String titleKey;
  final String descKey;

  _FeatureData({
    required this.icon,
    required this.color,
    required this.titleKey,
    required this.descKey,
  });
}
