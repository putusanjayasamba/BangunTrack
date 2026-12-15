import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/widgets/auth_brand_panel.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/dashboard_sidebar.dart';

/// Kerangka layout responsif untuk halaman Login dan Register.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.child,
  });

  final Widget child;

  static const double _desktopBreakpoint = 900;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.pageBackground,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= _desktopBreakpoint) {
            return Row(
              children: [
                const Expanded(
                  flex: 44,
                  child: AuthBrandPanel(),
                ),
                Expanded(
                  flex: 56,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 32,
                      ),
                      child: _AuthCardContainer(
                        horizontalPadding: 34,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // Mobile-first: brand kompak + form kartu, nuansa bersih/native.
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.brandDark,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const CustomPaint(
                              painter: BangunTrackLogoPainter(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                  children: [
                                    TextSpan(
                                        text: 'Bangun',
                                        style: TextStyle(color: AppTheme.textPrimary)),
                                    TextSpan(
                                        text: 'Track',
                                        style: TextStyle(color: AppTheme.primaryGreen)),
                                  ],
                                ),
                              ),
                              SizedBox(height: 1),
                              Text('Progres Proyek & RAB',
                                  style: TextStyle(
                                      fontSize: 11.5, color: AppTheme.textSecondary)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackground,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFE7EBE4)),
                          boxShadow: AppTheme.softShadow,
                        ),
                        child: child,
                      ),
                      const SizedBox(height: 16),
                      const Center(
                        child: Text(
                          'Data akun dilindungi dan digunakan hanya untuk mengakses workspace Anda.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AuthCardContainer extends StatelessWidget {
  const _AuthCardContainer({
    required this.horizontalPadding,
    required this.child,
  });

  final double horizontalPadding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 32,
            ),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6E9E2)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D0F241C),
                  blurRadius: 28,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: child,
          ),
          const SizedBox(height: 16),
          const Text(
            'Data akun dilindungi dan digunakan hanya untuk mengakses workspace Anda.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
