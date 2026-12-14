import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/core/utils/currency_formatter.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Banner peringatan saat realisasi biaya melebihi batas anggaran sesuai progres.
class CostOverrunBanner extends StatelessWidget {
  const CostOverrunBanner({
    super.key,
    required this.overBudgetItems,
    required this.onViewTransactions,
  });

  final List<RabWorkItem> overBudgetItems;
  final VoidCallback onViewTransactions;

  @override
  Widget build(BuildContext context) {
    if (overBudgetItems.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5EB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD9B6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: Color(0xFFC2410C),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Perhatian: Realisasi biaya melampaui progres',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7C2D12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...overBudgetItems.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 520;
                  final detailColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ${item.name} · Kelebihan ${CurrencyFormatter.formatIdr(item.overBudgetAmount)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Realisasi ${CurrencyFormatter.formatIdr(item.realizationAmount)} melebihi batas ${CurrencyFormatter.formatIdr(item.progressBudgetLimit)}, yaitu ${item.progressPercent.round()}% progres × ${CurrencyFormatter.formatIdr(item.rabValue)} nilai RAB.',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                    ],
                  );

                  final actionLink = TextButton(
                    onPressed: onViewTransactions,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF7C2D12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Lihat Transaksi →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );

                  if (isCompact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        detailColumn,
                        const SizedBox(height: 6),
                        actionLink,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: detailColumn),
                      const SizedBox(width: 12),
                      actionLink,
                    ],
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
