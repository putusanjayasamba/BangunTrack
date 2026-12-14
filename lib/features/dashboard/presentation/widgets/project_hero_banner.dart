import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Kartu banner proyek aktif di bagian atas Ringkasan Proyek.
class ProjectHeroBanner extends StatelessWidget {
  const ProjectHeroBanner({
    super.key,
    required this.project,
  });

  final ProjectSummary project;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFF133327),
              Color(0xFF184233),
            ],
          ),
        ),
        child: CustomPaint(
          painter: _ArchitecturalWireframePainter(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1F276),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFF133327),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        project.status.label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: Color(0xFF11211B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  project.code,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF9EB5AA),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  project.name,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    height: 1.2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: Color(0xFFA7B8B0),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        project.location,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFFB7C6BE),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArchitecturalWireframePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1;

    const step = 28.0;
    for (double x = size.width * 0.45; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(
        Offset(size.width * 0.45, y),
        Offset(size.width, y),
        gridPaint,
      );
    }

    final wirePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    final startX = size.width * 0.62;
    final endX = size.width * 0.96;
    final midX = (startX + endX) / 2;
    final topY = size.height * 0.06;
    final bottomY = size.height * 0.96;

    // Sketsa wireframe struktur isometrik di sisi kanan banner.
    final frame = Path()
      ..moveTo(startX, size.height * 0.56)
      ..lineTo(midX, topY)
      ..lineTo(endX, size.height * 0.46)
      ..lineTo(midX, bottomY)
      ..close();
    canvas.drawPath(frame, wirePaint);

    canvas.drawLine(
      Offset(startX + 18, size.height * 0.42),
      Offset(endX - 18, size.height * 0.64),
      wirePaint,
    );
    canvas.drawLine(
      Offset(midX - 24, size.height * 0.22),
      Offset(midX + 24, size.height * 0.80),
      wirePaint,
    );
    canvas.drawLine(
      Offset(startX + 28, size.height * 0.72),
      Offset(endX - 14, size.height * 0.24),
      wirePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
