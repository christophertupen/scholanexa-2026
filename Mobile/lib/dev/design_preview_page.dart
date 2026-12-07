import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/widgets/app_avatar.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/empty_state.dart';
import '../core/widgets/section_header.dart';
import '../core/widgets/status_badge.dart';

/// Galeri sementara untuk memverifikasi design system Stage 0–1.
///
/// Halaman ini akan digantikan oleh router + splash/auth pada Stage 3.
class DesignPreviewPage extends StatefulWidget {
  const DesignPreviewPage({super.key});

  @override
  State<DesignPreviewPage> createState() => _DesignPreviewPageState();
}

class _DesignPreviewPageState extends State<DesignPreviewPage> {
  final TextEditingController _emailController =
      TextEditingController(text: 'siswa1@scholanexa.test');
  final TextEditingController _passwordController =
      TextEditingController(text: 'password');

  int _navIndex = 0;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.xxxl,
              ),
              children: [
                const _PreviewHeader(),
                const SizedBox(height: AppSpacing.xl),
                const _HeroCard(),
                const SizedBox(height: AppSpacing.lg),
                const _StatsRow(),
                const SizedBox(height: AppSpacing.xxl),
                SectionHeader(
                  title: 'Jadwal Hari Ini',
                  subtitle: 'Senin, 2 Desember 2026',
                  actionLabel: 'Lihat semua',
                  onAction: () {},
                ),
                const SizedBox(height: AppSpacing.md),
                const AppCard(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  child: Column(
                    children: [
                      _ScheduleRow(
                        time: '07:30',
                        subject: 'Matematika',
                        teacher: 'Bu Ratna · XII IPA 1',
                        badge: StatusBadge(
                          label: 'Berlangsung',
                          tone: StatusTone.success,
                          showDot: true,
                        ),
                      ),
                      Divider(height: 1),
                      _ScheduleRow(
                        time: '09:15',
                        subject: 'Bahasa Indonesia',
                        teacher: 'Pak Hendra · XII IPA 1',
                        badge: StatusBadge(
                          label: 'Selesai',
                          tone: StatusTone.neutral,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                SectionHeader(
                  title: 'Tagihan',
                  subtitle: 'SPP Desember 2026',
                  actionLabel: 'Riwayat',
                  onAction: () {},
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.amberSoft,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.amber,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rp 450.000',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Jatuh tempo 10 Des 2026',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const StatusBadge(
                        label: 'Belum Dibayar',
                        tone: StatusTone.warning,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const SectionHeader(
                  title: 'Komponen',
                  subtitle: 'Tombol, input, dan label status',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppButton(
                        label: 'Simpan Perubahan',
                        icon: Icons.check_rounded,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Batalkan',
                        variant: AppButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Lihat detail',
                        variant: AppButtonVariant.ghost,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          StatusBadge(
                            label: 'Lulus',
                            tone: StatusTone.success,
                          ),
                          StatusBadge(
                            label: 'Hadir',
                            tone: StatusTone.info,
                            showDot: true,
                          ),
                          StatusBadge(
                            label: 'Terlambat',
                            tone: StatusTone.warning,
                          ),
                          StatusBadge(
                            label: 'Alpa',
                            tone: StatusTone.danger,
                          ),
                          StatusBadge(
                            label: 'Baru',
                            tone: StatusTone.coral,
                          ),
                          StatusBadge(
                            label: 'Draft',
                            tone: StatusTone.neutral,
                          ),
                          StatusBadge(
                            label: 'Bank Soal',
                            tone: StatusTone.purple,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppTextField(
                        label: 'Email',
                        hint: 'nama@scholanexa.test',
                        prefixIcon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        controller: _emailController,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'Password',
                        hint: 'Minimal 8 karakter',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: true,
                        controller: _passwordController,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Menyimpan…',
                        loading: true,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: EmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'Belum ada tugas',
                    description:
                        'Tugas yang diberikan guru akan muncul di sini.',
                    action: AppButton(
                      label: 'Muat ulang',
                      size: AppButtonSize.medium,
                      expanded: false,
                      variant: AppButtonVariant.secondary,
                      icon: Icons.refresh_rounded,
                      onPressed: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _PreviewBottomNav(
        index: _navIndex,
        onChanged: (index) => setState(() => _navIndex = index),
      ),
    );
  }
}

class _PreviewHeader extends StatelessWidget {
  const _PreviewHeader();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        const AppAvatar(name: 'Raka Pratama', size: 46, showOnlineDot: true),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Selamat pagi,', style: textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(
                'Raka Pratama',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
        _CircleIconButton(
          icon: Icons.notifications_none_rounded,
          showDot: true,
          onTap: () {},
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, size: 21, color: AppColors.ink),
            ),
          ),
        ),
        if (showDot)
          Positioned(
            top: 10,
            right: 11,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.coral,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: AppColors.coralGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.card,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: AppColors.white.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: const Text(
                      'Semester Ganjil',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.school_rounded,
                    color: AppColors.white,
                    size: 22,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Tahun Ajaran\n2026 / 2027',
                style: TextStyle(
                  fontSize: 24,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: const LinearProgressIndicator(
                  value: 0.68,
                  minHeight: 7,
                  backgroundColor: Color(0x4DFFFFFF),
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              const Row(
                children: [
                  Text(
                    '68% kegiatan selesai',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.white,
                    ),
                  ),
                  Spacer(),
                  Text(
                    'Sisa 4 minggu',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: _StatTile(
            icon: Icons.assignment_turned_in_outlined,
            iconColor: AppColors.blue,
            iconBackground: AppColors.blueSoft,
            value: '3',
            label: 'Tugas aktif',
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatTile(
            icon: Icons.menu_book_rounded,
            iconColor: AppColors.purple,
            iconBackground: AppColors.purpleSoft,
            value: '12',
            label: 'Materi',
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatTile(
            icon: Icons.insights_rounded,
            iconColor: AppColors.green,
            iconBackground: AppColors.greenSoft,
            value: '87',
            label: 'Rata-rata',
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.time,
    required this.subject,
    required this.teacher,
    required this.badge,
  });

  final String time;
  final String subject;
  final String teacher;
  final Widget badge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              time,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            width: 3,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.coral,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  teacher,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          badge,
        ],
      ),
    );
  }
}

class _PreviewBottomNav extends StatelessWidget {
  const _PreviewBottomNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<(IconData, String)> _items = [
    (Icons.home_rounded, 'Beranda'),
    (Icons.calendar_month_rounded, 'Jadwal'),
    (Icons.menu_book_rounded, 'Belajar'),
    (Icons.insights_rounded, 'Nilai'),
    (Icons.person_rounded, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: _items[i].$1,
                    label: _items[i].$2,
                    selected: i == index,
                    onTap: () => onChanged(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.coral : AppColors.textTertiary;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: selected ? AppColors.coral : Colors.transparent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
