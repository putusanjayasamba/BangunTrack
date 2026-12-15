import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';

/// Menu navigasi utama pada sidebar Dashboard BangunTrack.
enum DashboardSection {
  ringkasan('Ringkasan', Icons.grid_view_outlined),
  dataProyek('Data Proyek', Icons.folder_outlined),
  itemPekerjaan('Item Pekerjaan', Icons.receipt_long_outlined),
  realisasiBiaya('Realisasi Biaya', Icons.account_balance_wallet_outlined);

  const DashboardSection(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Sidebar gelap BangunTrack sesuai desain Figma Make.
class DashboardSidebar extends StatelessWidget {
  const DashboardSidebar({
    super.key,
    required this.activeSection,
    required this.onSelectSection,
    required this.user,
    required this.onSignOut,
    this.isSigningOut = false,
  });

  final DashboardSection activeSection;
  final ValueChanged<DashboardSection> onSelectSection;
  final AuthUserInfo user;
  final VoidCallback onSignOut;
  final bool isSigningOut;

  static const Color _sidebarBackground = Color(0xFF11211B);
  static const Color _sidebarDivider = Color(0xFF1E332B);
  static const Color _activePillColor = Color(0xFFD1F276);

  @override
  Widget build(BuildContext context) {
    final displayName =
        (user.fullName != null && user.fullName!.trim().isNotEmpty)
            ? user.fullName!.trim()
            : user.email;
    final initials = buildUserInitials(displayName);

    return Container(
      width: 224,
      color: _sidebarBackground,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 18, 18),
              child: BangunTrackBrandHeader(),
            ),
            const Divider(height: 1, thickness: 1, color: _sidebarDivider),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 18, 18, 10),
              child: Text(
                'WORKSPACE',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: Color(0xFF7D9188),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: DashboardSection.values.map((section) {
                  final isActive = section == activeSection;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: isActive ? _activePillColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => onSelectSection(section),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                section.icon,
                                size: 17,
                                color: isActive
                                    ? _sidebarBackground
                                    : const Color(0xFF9EB0A8),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  section.label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isActive
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isActive
                                        ? _sidebarBackground
                                        : const Color(0xFFC2D0CA),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 1, thickness: 1, color: _sidebarDivider),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E342B),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF2D493D)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF8FA39A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Keluar',
                    onPressed: isSigningOut ? null : onSignOut,
                    icon: isSigningOut
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFA7B8B0),
                            ),
                          )
                        : const Icon(
                            Icons.logout_rounded,
                            size: 17,
                            color: Color(0xFFA7B8B0),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String buildUserInitials(String text) {
    final parts = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'BT';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}

/// Header logo dan nama aplikasi BangunTrack untuk sidebar dan navbar mobile.
class BangunTrackBrandHeader extends StatelessWidget {
  const BangunTrackBrandHeader({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 28.0 : 30.0;
    final titleSize = compact ? 15.5 : 16.5;
    final subtitleSize = compact ? 9.5 : 10.0;

    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        SizedBox(
          width: iconSize,
          height: iconSize,
          child: const CustomPaint(painter: BangunTrackLogoPainter()),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    letterSpacing: -0.2,
                  ),
                  children: const [
                    TextSpan(
                      text: 'Bangun',
                      style: TextStyle(color: Colors.white),
                    ),
                    TextSpan(
                      text: 'Track',
                      style: TextStyle(color: AppTheme.brandAccent),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                'Progres Proyek & RAB',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: subtitleSize,
                  color: const Color(0xFF9EB0A8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class BangunTrackLogoPainter extends CustomPainter {
  const BangunTrackLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final housePath = Path()
      ..moveTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.92, h * 0.41)
      ..lineTo(w * 0.84, h * 0.41)
      ..lineTo(w * 0.84, h * 0.89)
      ..quadraticBezierTo(w * 0.84, h * 0.93, w * 0.78, h * 0.93)
      ..lineTo(w * 0.22, h * 0.93)
      ..quadraticBezierTo(w * 0.16, h * 0.93, w * 0.16, h * 0.89)
      ..lineTo(w * 0.16, h * 0.41)
      ..lineTo(w * 0.08, h * 0.41)
      ..close();

    canvas.drawPath(
      housePath,
      Paint()
        ..color = AppTheme.brandAccent
        ..style = PaintingStyle.fill,
    );

    final barPaint = Paint()
      ..color = AppTheme.brandDark
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.27, h * 0.66, w * 0.10, h * 0.18),
        const Radius.circular(1.2),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.44, h * 0.56, w * 0.10, h * 0.28),
        const Radius.circular(1.2),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.61, h * 0.45, w * 0.10, h * 0.39),
        const Radius.circular(1.2),
      ),
      barPaint,
    );

    final arrowPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final arrowPath = Path()
      ..moveTo(w * 0.20, h * 0.79)
      ..lineTo(w * 0.52, h * 0.57)
      ..lineTo(w * 0.63, h * 0.63)
      ..lineTo(w * 0.86, h * 0.34);
    canvas.drawPath(arrowPath, arrowPaint);

    // Ujung panah putih agar sesuai ikon BangunTrack.
    final headPath = Path()
      ..moveTo(w * 0.93, h * 0.27)
      ..lineTo(w * 0.77, h * 0.31)
      ..lineTo(w * 0.89, h * 0.43)
      ..close();
    canvas.drawPath(
      headPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
