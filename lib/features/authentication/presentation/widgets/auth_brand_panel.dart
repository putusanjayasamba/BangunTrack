import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/core/constants/app_constants.dart';

/// Panel branding kiri untuk halaman autentikasi (dan header ringkas di mobile).
class AuthBrandPanel extends StatelessWidget {
  const AuthBrandPanel({
    super.key,
    this.isCompact = false,
  });

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppTheme.brandDark,
      child: CustomPaint(
        painter: _AuthGridPainter(),
        child: isCompact ? _buildCompact(context) : _buildDesktop(),
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Row(
          children: const [
            _BrandHeader(),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktop() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _BrandHeader(),
          const Spacer(flex: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.brandBadgeFill,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppTheme.brandBadgeBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppTheme.brandAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Kendali proyek dalam satu tempat',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFD5DFDA),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      height: 1.18,
                      letterSpacing: -0.6,
                    ),
                    children: [
                      TextSpan(
                        text: 'Bangun lebih terukur,\n',
                        style: TextStyle(color: Colors.white),
                      ),
                      TextSpan(
                        text: 'biaya lebih terkendali.',
                        style: TextStyle(color: AppTheme.brandAccent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pantau progres pekerjaan, bandingkan realisasi biaya dengan RAB, dan simpan dokumentasi proyek secara rapi.',
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.55,
                    color: Color(0xFFA7B8B0),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(flex: 5),
          const Text(
            'BangunTrack · Progres Proyek & RAB',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF81968D),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 36,
          height: 36,
          child: CustomPaint(painter: _BangunTrackLogoPainter()),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  letterSpacing: -0.3,
                ),
                children: [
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
            ),
            const SizedBox(height: 2),
            Text(
              'Progres Proyek & RAB',
              style: TextStyle(
                fontSize: 11.5,
                color: const Color(0xFFB7C6BE),
                fontWeight: FontWeight.w400,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AuthGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.brandGridLine
      ..strokeWidth = 1.0;

    const double step = 32;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BangunTrackLogoPainter extends CustomPainter {
  const _BangunTrackLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final housePath = Path()
      ..moveTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.94, h * 0.42)
      ..lineTo(w * 0.86, h * 0.42)
      ..lineTo(w * 0.86, h * 0.90)
      ..quadraticBezierTo(w * 0.86, h * 0.94, w * 0.80, h * 0.94)
      ..lineTo(w * 0.20, h * 0.94)
      ..quadraticBezierTo(w * 0.14, h * 0.94, w * 0.14, h * 0.90)
      ..lineTo(w * 0.14, h * 0.42)
      ..lineTo(w * 0.06, h * 0.42)
      ..close();

    final fillPaint = Paint()
      ..color = AppTheme.brandAccent
      ..style = PaintingStyle.fill;
    canvas.drawPath(housePath, fillPaint);

    final barPaint = Paint()
      ..color = AppTheme.brandDark
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.27, h * 0.66, w * 0.10, h * 0.18),
        const Radius.circular(1.5),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.44, h * 0.56, w * 0.10, h * 0.28),
        const Radius.circular(1.5),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.61, h * 0.45, w * 0.10, h * 0.39),
        const Radius.circular(1.5),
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
      ..moveTo(w * 0.22, h * 0.78)
      ..lineTo(w * 0.52, h * 0.55)
      ..lineTo(w * 0.64, h * 0.62)
      ..lineTo(w * 0.88, h * 0.33);
    canvas.drawPath(arrowPath, arrowPaint);

    final headPath = Path()
      ..moveTo(w * 0.74, h * 0.33)
      ..lineTo(w * 0.89, h * 0.32)
      ..lineTo(w * 0.88, h * 0.47);
    canvas.drawPath(headPath, arrowPaint);

    // Pastikan nama aplikasi tetap konsisten untuk semantic tree bila perlu.
    assert(AppConstants.appName == 'BangunTrack');
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
