import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../providers/finance_provider.dart';
import '../providers/notification_provider.dart';

/// Halaman pengaturan Notifikasi & Pengingat lokal PayoCatet.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  bool _isSendingTest = false;

  static const _weekdays = <(int day, String shortLabel)>[
    (DateTime.monday, 'Sen'),
    (DateTime.tuesday, 'Sel'),
    (DateTime.wednesday, 'Rab'),
    (DateTime.thursday, 'Kam'),
    (DateTime.friday, 'Jum'),
    (DateTime.saturday, 'Sab'),
    (DateTime.sunday, 'Min'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationProvider>().refreshPermissionStatus();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<NotificationProvider>().refreshPermissionStatus();
    }
  }

  void _showMessage(String message, {bool offerSettings = false}) {
    if (!mounted) return;
    final notifications = context.read<NotificationProvider>();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          action: offerSettings
              ? SnackBarAction(
                  label: 'Setelan HP',
                  onPressed: () => notifications.openSystemSettings(),
                )
              : null,
        ),
      );
  }

  Future<void> _pickDailyTime(NotificationProvider notifications) async {
    final current = notifications.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current.dailyHour,
        minute: current.dailyMinute,
      ),
      helpText: 'Pilih Jam Pengingat Harian',
      cancelText: 'Batal',
      confirmText: 'Simpan',
    );
    if (picked == null || !mounted) return;
    await notifications.setDailyTime(hour: picked.hour, minute: picked.minute);
    _showMessage(
      'Jam pengingat harian diatur ke ${notifications.settings.formattedDailyTime}',
    );
  }

  Future<void> _toggleDaily(
    NotificationProvider notifications,
    bool value,
  ) async {
    final ok = await notifications.setDailyReminderEnabled(value);
    if (!mounted) return;
    if (!ok) {
      _showMessage(
        'Izin notifikasi HP belum diaktifkan.',
        offerSettings: true,
      );
      return;
    }
    _showMessage(
      value
          ? 'Pengingat harian aktif setiap jam ${notifications.settings.formattedDailyTime}'
          : 'Pengingat harian dimatikan',
    );
  }

  Future<void> _toggleRecurring(
    NotificationProvider notifications,
    bool value,
  ) async {
    final ok = await notifications.setRecurringReminderEnabled(value);
    if (!mounted) return;
    if (!ok) {
      _showMessage(
        'Izin notifikasi HP belum diaktifkan.',
        offerSettings: true,
      );
      return;
    }
    _showMessage(
      value
          ? 'Pengingat H-1 transaksi rutin diaktifkan'
          : 'Pengingat transaksi rutin dimatikan',
    );
  }

  Future<void> _toggleSavings(
    NotificationProvider notifications,
    bool value,
  ) async {
    final ok = await notifications.setSavingsReminderEnabled(value);
    if (!mounted) return;
    if (!ok) {
      _showMessage(
        'Izin notifikasi HP belum diaktifkan.',
        offerSettings: true,
      );
      return;
    }
    _showMessage(
      value
          ? 'Pengingat target tabungan diaktifkan'
          : 'Pengingat target tabungan dimatikan',
    );
  }

  Future<void> _sendTest(NotificationProvider notifications) async {
    if (_isSendingTest) return;
    setState(() => _isSendingTest = true);
    try {
      final sent = await notifications.sendTestNotification();
      if (!mounted) return;
      if (sent) {
        _showMessage('Notifikasi tes terkirim! Cek panel notifikasi HP kamu.');
      } else {
        _showMessage(
          'Izin notifikasi HP belum diizinkan.',
          offerSettings: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingTest = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final notifications = context.watch<NotificationProvider>();
    final finance = context.watch<FinanceProvider>();
    final settings = notifications.settings;

    final activeRecurringCount =
        finance.recurringTransactions.where((r) => r.isActive).length;
    final activeSavingsWithDeadline = finance.savingsGoals
        .where((g) => !g.isCompleted && g.deadline != null)
        .length;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Notifikasi & Pengingat'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (!notifications.permissionGranted) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_off_outlined,
                        color: colorScheme.onErrorContainer,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Izin notifikasi belum aktif di HP ini',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Aktifkan izin agar PayoCatet bisa mengirimkan pengingat harian, tagihan rutin, dan target tabungan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final granted =
                                await notifications.requestPermission();
                            if (!mounted) return;
                            if (!granted) {
                              _showMessage(
                                'Buka Setelan HP untuk mengaktifkan notifikasi PayoCatet.',
                                offerSettings: true,
                              );
                            }
                          },
                          child: const Text('Izinkan Notifikasi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => notifications.openSystemSettings(),
                        child: const Text('Setelan HP'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 1. Pengingat Catat Harian
          _ReminderCard(
            icon: Icons.notifications_active_outlined,
            title: 'Pengingat Catat Harian',
            subtitle:
                'Ingatkan setiap hari agar pengeluaran harian tidak lupa dicatat.',
            trailing: Switch(
              key: const ValueKey('notif_daily_switch'),
              value: settings.dailyReminderEnabled,
              onChanged: (v) => _toggleDaily(notifications, v),
            ),
            footer: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _pickDailyTime(notifications),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? accent.primary.withValues(alpha: 0.14)
                      : accent.soft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accent.primary.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 19,
                      color: accent.adaptiveLabel(isDark),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Jam Pengingat',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      settings.formattedDailyTime,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: accent.adaptiveAccent(isDark),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Pengingat Transaksi Rutin
          _ReminderCard(
            icon: Icons.event_repeat_rounded,
            title: 'Pengingat Transaksi Rutin',
            subtitle:
                'Notifikasi H-1 jam 09:00 sebelum tagihan atau jadwal rutin jatuh tempo.',
            trailing: Switch(
              key: const ValueKey('notif_recurring_switch'),
              value: settings.recurringReminderEnabled,
              onChanged: (v) => _toggleRecurring(notifications, v),
            ),
            footer: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    activeRecurringCount > 0
                        ? '$activeRecurringCount jadwal rutin aktif dipantau otomatis.'
                        : 'Belum ada jadwal rutin aktif. Tambah di menu Transaksi Rutin.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Pengingat Target Tabungan
          _ReminderCard(
            icon: Icons.savings_outlined,
            title: 'Pengingat Target Tabungan',
            subtitle:
                'Pengingat setor mingguan (09:00) dan H-3 sebelum deadline target.',
            trailing: Switch(
              key: const ValueKey('notif_savings_switch'),
              value: settings.savingsReminderEnabled,
              onChanged: (v) => _toggleSavings(notifications, v),
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Hari pengingat mingguan (${settings.savingsWeeklyDayLabel}, 09:00)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _weekdays.map((entry) {
                    final (day, label) = entry;
                    final selected = settings.savingsWeeklyDay == day;
                    return InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => notifications.setSavingsWeeklyDay(day),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.primary
                              : colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected
                                ? accent.primary
                                : colorScheme.outlineVariant,
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                            color: selected
                                ? accent.onPrimary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        activeSavingsWithDeadline > 0
                            ? '$activeSavingsWithDeadline target ber-deadline siap diingatkan H-3.'
                            : 'Tambahkan deadline di Target Tabungan untuk pengingat H-3 otomatis.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Tombol Uji Coba Notifikasi Instan
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              key: const ValueKey('notif_test_button'),
              onPressed: _isSendingTest
                  ? null
                  : () => _sendTest(notifications),
              icon: _isSendingTest
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: accent.onPrimary,
                      ),
                    )
                  : const Icon(Icons.notifications_rounded, size: 20),
              label: const Text('Kirim Notifikasi Tes'),
            ),
          ),
          const SizedBox(height: 14),

          // Info Privasi & Tips Xiaomi/HyperOS
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 19,
                  color: accent.adaptiveAccent(isDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Semua pengingat berjalan 100% lokal di HP tanpa server (tetap aktif saat offline). Jika memakai HP Xiaomi/HyperOS, pastikan penghemat baterai tidak membatasi PayoCatet agar jadwal pengingat masuk tepat waktu.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? accent.primary.withValues(alpha: 0.18)
                      : accent.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: isDark ? accent.darkAccent : AppColors.charcoalDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing,
            ],
          ),
          if (footer != null) ...[
            const SizedBox(height: 12),
            footer!,
          ],
        ],
      ),
    );
  }
}
