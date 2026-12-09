import 'package:flutter/material.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/core/utils/transaction_date_grouper.dart';
import 'package:spc_sosro/models/stock_transaction.dart';

/// Kotak riwayat transaksi yang dikelompokkan per tanggal.
/// Saat diketuk, kotak langsung terbuka menampilkan daftar transaksi pada tanggal tersebut.
class TransactionDateGroupCard extends StatelessWidget {
  final DailyTransactionGroup group;
  final bool isExpanded;
  final VoidCallback onToggle;
  final Widget Function(BuildContext context, StockTransaction tx) itemBuilder;

  const TransactionDateGroupCard({
    super.key,
    required this.group,
    required this.isExpanded,
    required this.onToggle,
    required this.itemBuilder,
  });

  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Ags',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  @override
  Widget build(BuildContext context) {
    final dayNum = group.date.day.toString().padLeft(2, '0');
    final monthShort = _shortMonths[group.date.month - 1];
    final weekdayName = _dayNames[group.date.weekday - 1];
    final formattedDate = DateFormatter.formatDate(group.date);

    final breakdownParts = <String>[];
    if (group.inCount > 0) breakdownParts.add('${group.inCount} Masuk');
    if (group.outCount > 0) breakdownParts.add('${group.outCount} Keluar');
    if (group.voidedCount > 0) breakdownParts.add('${group.voidedCount} Batal');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isExpanded
              ? AppColors.merahSosro.withValues(alpha: 0.45)
              : AppColors.garis,
          width: isExpanded ? 1.3 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggle,
              borderRadius: isExpanded
                  ? const BorderRadius.vertical(top: Radius.circular(14))
                  : BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Ikon Kalender Mini Tanggal
                    Container(
                      width: 48,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: isExpanded
                            ? AppColors.merahSosro
                            : AppColors.merahMuda,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isExpanded
                              ? AppColors.merahSosro
                              : AppColors.merahSosro.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            dayNum,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                              color: isExpanded
                                  ? Colors.white
                                  : AppColors.merahSosro,
                            ),
                          ),
                          Text(
                            monthShort.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: isExpanded
                                  ? Colors.white.withValues(alpha: 0.9)
                                  : AppColors.merahTua,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Info Tanggal & Ringkasan Mutasi Harian
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$weekdayName, $formattedDate',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.tinta,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${group.totalCount} Transaksi${breakdownParts.isNotEmpty ? ' • ${breakdownParts.join(' • ')}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.abuTinta,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (group.postedInBoxes > 0)
                                _buildMetricPill(
                                  text:
                                      '+${NumberFormatter.formatNumber(group.postedInBoxes)} Dus Masuk',
                                  bgColor: const Color(0xFFDCFCE7),
                                  textColor: const Color(0xFF15803D),
                                ),
                              if (group.postedOutBoxes > 0)
                                _buildMetricPill(
                                  text:
                                      '-${NumberFormatter.formatNumber(group.postedOutBoxes)} Dus Keluar',
                                  bgColor: AppColors.biruTrukMuda,
                                  textColor: AppColors.biruTruk,
                                ),
                              if (group.postedInBoxes == 0 &&
                                  group.postedOutBoxes == 0)
                                _buildMetricPill(
                                  text: '0 Dus aktif',
                                  bgColor: const Color(0xFFF1F5F9),
                                  textColor: AppColors.abuTinta,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Ikon Panah Buka / Tutup
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isExpanded
                            ? AppColors.merahMuda
                            : const Color(0xFFF8FAFC),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: isExpanded
                            ? AppColors.merahSosro
                            : AppColors.abuTinta,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Daftar Transaksi di Tanggal Tersebut (Saat Dibuka)
          if (isExpanded) ...[
            const Divider(height: 1, color: AppColors.garis),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(14),
                ),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < group.transactions.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    itemBuilder(context, group.transactions[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricPill({
    required String text,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
