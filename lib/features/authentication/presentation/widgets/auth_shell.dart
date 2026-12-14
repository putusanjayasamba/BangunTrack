import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/widgets/auth_brand_panel.dart';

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

          final cardPadding = constraints.maxWidth < 380 ? 22.0 : 28.0;
          return SingleChildScrollView(
            child: Column(
              children: [
                const AuthBrandPanel(isCompact: true),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                  child: _AuthCardContainer(
                    horizontalPadding: cardPadding,
                    child: child,
                  ),
                ),
              ],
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
