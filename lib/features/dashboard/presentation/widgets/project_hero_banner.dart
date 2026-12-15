import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Kartu banner proyek aktif di bagian atas Ringkasan Proyek.
class ProjectHeroBanner extends StatelessWidget {
  const ProjectHeroBanner({
    super.key,
    required this.project,
    this.progressPercent,
  });

  final ProjectSummary project;
  final double? progressPercent;

  @override
  Widget build(BuildContext context) {
    final progress = (progressPercent ?? 0).clamp(0.0, 100.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF122B22),
              Color(0xFF1C4535),
            ],
          ),
        ),
        child: CustomPaint(
          painter: _ArchitecturalWireframePainter(),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 420;
                final info = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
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
                    const SizedBox(height: 14),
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
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        height: 1.2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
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
                );

                final ring = _ProgressRing(percent: progress);
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      info,
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          ring,
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Progres Proyek',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Berdasarkan bobot pekerjaan',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.white.withValues(alpha: 0.72),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: info),
                    const SizedBox(width: 20),
                    ring,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.percent});
  final double percent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: CircularProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              strokeWidth: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFA3E635)),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${percent.round()}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Progres',
                style: TextStyle(
                  fontSize: 9.5,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ArchitecturalWireframePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridStartX = size.width * 0.44;
    final gridPaint = Paint()
      ..color = const Color(0xFFD1F276).withValues(alpha: 0.08)
      ..strokeWidth = 0.9;

    const step = 24.0;
    for (double x = gridStartX; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(
        Offset(gridStartX, y),
        Offset(size.width, y),
        gridPaint,
      );
    }

    // Garis bantu putus-putus arsitektural (bawah & kanan) sesuai desain kartu hijau.
    final dashedPaint = Paint()
      ..color = const Color(0xFFD1F276).withValues(alpha: 0.24)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    _drawDashedLine(
      canvas,
      Offset(gridStartX + 8, size.height * 0.94),
      Offset(size.width * 0.96, size.height * 0.94),
      dashedPaint,
    );
    _drawDashedLine(
      canvas,
      Offset(size.width * 0.91, size.height * 0.06),
      Offset(size.width * 0.91, size.height * 0.94),
      dashedPaint,
    );

    final wirePaint = Paint()
      ..color = const Color(0xFFD1F276).withValues(alpha: 0.22)
      ..strokeWidth = 1.15
      ..style = PaintingStyle.stroke;

    final innerWirePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 0.95
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    // Rangka isometrik bangunan bertingkat di sisi kanan banner.
    final roofTop = Path()
      ..moveTo(w * 0.46, h * 0.30)
      ..lineTo(w * 0.56, h * 0.22)
      ..lineTo(w * 0.92, h * 0.50)
      ..lineTo(w * 0.82, h * 0.62)
      ..close();
    canvas.drawPath(roofTop, wirePaint);

    final midDeck = Path()
      ..moveTo(w * 0.46, h * 0.58)
      ..lineTo(w * 0.66, h * 0.44)
      ..lineTo(w * 0.92, h * 0.66)
      ..lineTo(w * 0.72, h * 0.84)
      ..close();
    canvas.drawPath(midDeck, wirePaint);

    // Kolom vertikal struktur bangunan.
    final columns = <List<Offset>>[
      [Offset(w * 0.46, h * 0.30), Offset(w * 0.46, h * 0.92)],
      [Offset(w * 0.56, h * 0.08), Offset(w * 0.56, h * 0.86)],
      [Offset(w * 0.64, h * 0.26), Offset(w * 0.64, h * 0.94)],
      [Offset(w * 0.74, h * 0.36), Offset(w * 0.74, h * 0.92)],
      [Offset(w * 0.82, h * 0.42), Offset(w * 0.82, h * 0.94)],
    ];
    for (final col in columns) {
      canvas.drawLine(col[0], col[1], wirePaint);
    }

    // Garis perspektif rangka tambahan.
    canvas.drawLine(
      Offset(w * 0.46, h * 0.44),
      Offset(w * 0.88, h * 0.16),
      innerWirePaint,
    );
    canvas.drawLine(
      Offset(w * 0.46, h * 0.74),
      Offset(w * 0.95, h * 0.38),
      innerWirePaint,
    );
    canvas.drawLine(
      Offset(w * 0.54, h * 0.62),
      Offset(w * 0.94, h * 0.94),
      innerWirePaint,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashLength = 4.5;
    const gapLength = 4.0;
    final delta = end - start;
    final distance = delta.distance;
    if (distance <= 0) return;
    final direction = delta / distance;
    double drawn = 0;
    while (drawn < distance) {
      final next = (drawn + dashLength).clamp(0.0, distance);
      canvas.drawLine(
        start + direction * drawn,
        start + direction * next,
        paint,
      );
      drawn += dashLength + gapLength;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
