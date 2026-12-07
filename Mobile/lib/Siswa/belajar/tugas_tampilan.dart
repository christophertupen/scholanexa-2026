import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../models/tugas_item.dart';

/// Label status tugas yang dipakai daftar dan halaman detail.
StatusBadge badgeStatusTugas(StatusTugas status) {
  return switch (status) {
    StatusTugas.belumDikumpul => const StatusBadge(
        label: 'Belum Dikumpul',
        tone: StatusTone.warning,
        showDot: true,
      ),
    StatusTugas.sudahDikumpul => const StatusBadge(
        label: 'Sudah Dikumpul',
        tone: StatusTone.success,
        showDot: true,
      ),
    StatusTugas.terlambat => const StatusBadge(
        label: 'Terlambat',
        tone: StatusTone.danger,
        showDot: true,
      ),
    StatusTugas.dinilai => const StatusBadge(
        label: 'Dinilai',
        tone: StatusTone.info,
        icon: Icons.check_circle_outline_rounded,
      ),
  };
}

/// Teks tenggat ringkas untuk kartu daftar, mis. `Berakhir 5 Nov 2026`.
String labelTenggatRingkas(DateTime deadline, {DateTime? sekarang}) {
  final local = deadline.toLocal();
  final now = sekarang ?? DateTime.now();

  if (AppFormatters.hariSama(local, now)) {
    return 'Berakhir hari ini, ${AppFormatters.jamTitik(local)}';
  }

  if (AppFormatters.hariSama(local, now.add(const Duration(days: 1)))) {
    return 'Berakhir besok, ${AppFormatters.jamTitik(local)}';
  }

  return 'Berakhir ${AppFormatters.tanggalPendek(local)}';
}

/// Teks tenggat lengkap untuk halaman detail.
String labelTenggatPenuh(DateTime deadline, {DateTime? sekarang}) {
  final local = deadline.toLocal();
  final now = sekarang ?? DateTime.now();
  final jam = '${AppFormatters.jamTitik(local)} WIB';

  if (AppFormatters.hariSama(local, now)) {
    return 'Hari ini, $jam';
  }

  if (AppFormatters.hariSama(local, now.add(const Duration(days: 1)))) {
    return 'Besok, $jam';
  }

  return '${AppFormatters.tanggalPendek(local)}, $jam';
}

/// Ikon dan warna baris tenggat sesuai status.
(IconData, Color) visualTenggat(
  StatusTugas status,
  DateTime deadline, {
  DateTime? sekarang,
}) {
  if (status == StatusTugas.terlambat) {
    return (Icons.error_outline_rounded, AppColors.red);
  }

  final lokal = deadline.toLocal();

  if (status == StatusTugas.belumDikumpul &&
      AppFormatters.hariSama(lokal, sekarang ?? DateTime.now())) {
    return (Icons.schedule_rounded, AppColors.amber);
  }

  return (Icons.calendar_today_rounded, AppColors.textTertiary);
}

/// Baris ikon + teks tenggat yang aman dipakai di dalam `Expanded`.
class TenggatInfo extends StatelessWidget {
  const TenggatInfo({
    super.key,
    required this.deadline,
    required this.status,
    this.ringkas = true,
  });

  final DateTime deadline;
  final StatusTugas status;
  final bool ringkas;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = visualTenggat(status, deadline);
    final label =
        ringkas ? labelTenggatRingkas(deadline) : labelTenggatPenuh(deadline);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: color,
                  fontWeight: status == StatusTugas.terlambat
                      ? FontWeight.w600
                      : FontWeight.w500,
                ),
          ),
        ),
      ],
    );
  }
}
