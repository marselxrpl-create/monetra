import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../services/notification_service.dart';
import '../../services/storage_service.dart';
import '../../services/pin_service.dart';
import '../../state/finance_provider.dart';
import '../../state/settings_provider.dart';
import '../onboarding/onboarding_screen.dart';
import 'privacy_policy_screen.dart';

/// Settings replace the "profile" page because Monetra has no accounts.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  String _busyLabel = '';

  // --------------------------------------------------------------- profile

  Future<void> _editNickname(SettingsProvider settings) async {
    final TextEditingController controller = TextEditingController(
      text: settings.nickname,
    );
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Nama panggilan'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama',
            hintText: 'Contoh: Marsel',
            counterText: '',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    await settings.setNickname(result);
  }

  Future<void> _pickPhoto() async {
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 640,
        imageQuality: 85,
      );
      if (picked == null) return;
      final String stored = await StorageService.persistPickedImage(picked);
      if (!mounted) return;
      await context.read<SettingsProvider>().setPhotoPath(stored);
      if (!mounted) return;
      AppSnackBar.success(context, 'Foto profil diperbarui');
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Gagal memilih foto: $error');
    }
  }

  // ------------------------------------------------------------ preferences

  Future<void> _pickCurrency(SettingsProvider settings) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Mata uang',
                  style: Theme.of(sheetContext).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Nominal selalu disimpan sebagai bilangan bulat rupiah.',
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                for (final String symbol in SettingsProvider.currencyOptions)
                  OptionTile(
                    label: symbol.trim().isEmpty
                        ? Money.format(150000, withSymbol: '')
                        : Money.format(150000, withSymbol: symbol),
                    subtitle: symbol.trim().isEmpty
                        ? 'Tanpa simbol'
                        : 'Simbol ${symbol.trim()}',
                    selected: settings.currencySymbol == symbol,
                    onTap: () {
                      settings.setCurrencySymbol(symbol);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDateFormat(SettingsProvider settings) async {
    const List<String> labels = <String>[
      '30/10/2026',
      '30 Okt 2026',
      '2026-10-30',
    ];
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Format tanggal',
                  style: Theme.of(sheetContext).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                for (int index = 0; index < labels.length; index++)
                  OptionTile(
                    label: labels[index],
                    subtitle: AppDate.format(DateTime.now(), pattern: index),
                    selected: settings.dateFormat == index,
                    onTap: () {
                      settings.setDateFormat(index);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickReminderTime(SettingsProvider settings) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
      ),
      helpText: 'Jam pengingat harian',
    );
    if (picked == null) return;
    await settings.setReminderTime(picked.hour, picked.minute);
  }

  Future<void> _requestNotificationPermission() async {
    final bool granted = await NotificationService.instance.requestPermission();
    if (!mounted) return;
    if (granted) {
      await context.read<SettingsProvider>().syncNotifications();
      if (!mounted) return;
      AppSnackBar.success(context, 'Izin notifikasi diberikan');
    } else {
      AppSnackBar.warning(
        context,
        'Izin notifikasi belum diberikan. Aktifkan lewat pengaturan Android.',
      );
    }
  }

  // ------------------------------------------------------------------- data

  Future<void> _exportCsv() async {
    final List<dynamic> transactions = context
        .read<FinanceProvider>()
        .transactions;
    if (transactions.isEmpty) {
      AppSnackBar.warning(context, 'Belum ada transaksi untuk diekspor');
      return;
    }
    setState(() {
      _busy = true;
      _busyLabel = 'Menyiapkan ekspor CSV...';
    });
    try {
      final String name = await StorageService.exportTransactionsCsv(
        transactions.cast(),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.success(context, 'CSV siap: $name');
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.error(context, 'Gagal mengekspor: $error');
    }
  }

  Future<void> _createBackup() async {
    setState(() {
      _busy = true;
      _busyLabel = 'Membuat backup database...';
    });
    try {
      final String name = await StorageService.createBackup();
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.success(context, 'Backup dibuat: $name');
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.error(context, 'Gagal membuat backup: $error');
    }
  }

  Future<void> _restoreFromFile() async {
    try {
      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: FileType.any,
      );
      if (files.isEmpty) return;
      final String? path = files.first.path;
      if (path == null) {
        if (!mounted) return;
        AppSnackBar.error(context, 'File tidak dapat dibaca');
        return;
      }
      await _restoreFromPath(path);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Gagal memilih file: $error');
    }
  }

  Future<void> _restoreFromPath(String path) async {
    final BackupValidation validation = await StorageService.validateBackup(
      path,
    );
    if (!mounted) return;
    if (!validation.isValid) {
      AppSnackBar.error(context, validation.message);
      return;
    }
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Pulihkan data?',
      message:
          '${validation.message}\n\n'
          'Data yang ada sekarang akan diganti dengan isi backup. '
          'File database saat ini disimpan sebagai monetra.db.pre-restore.',
      confirmLabel: 'Pulihkan',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busy = true;
      _busyLabel = 'Memulihkan database...';
    });
    try {
      await StorageService.restoreBackup(path);
      if (!mounted) return;
      final FinanceProvider finance = context.read<FinanceProvider>();
      final SettingsProvider settings = context.read<SettingsProvider>();
      await finance.refreshAll();
      await settings.load();
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.success(context, 'Data berhasil dipulihkan');
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.error(context, 'Gagal memulihkan: $error');
    }
  }

  Future<void> _showLocalBackups() async {
    final List<BackupEntry> files = await StorageService.localBackups();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) {
        final ThemeData theme = Theme.of(sheetContext);
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Backup di perangkat',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tersimpan di folder dokumen aplikasi ini.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: files.isEmpty
                      ? const Center(child: Text('Belum ada file backup.'))
                      : ListView.separated(
                          itemCount: files.length,
                          separatorBuilder: (BuildContext context, int index) =>
                              const Divider(),
                          itemBuilder: (BuildContext context, int index) {
                            final BackupEntry file = files[index];
                            final int size = file.sizeBytes;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.storage_rounded,
                                color: AppColors.emerald,
                              ),
                              title: Text(
                                file.name,
                                style: theme.textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                '${(size / 1024).toStringAsFixed(0)} KB',
                                style: theme.textTheme.bodySmall,
                              ),
                              trailing: TextButton(
                                onPressed: () {
                                  Navigator.of(sheetContext).pop();
                                  _restoreFromPath(file.path);
                                },
                                child: const Text('Pulihkan'),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _wipeAllData() async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Hapus seluruh data?',
      message:
          'Semua transaksi, anggaran, target tabungan, dan pengaturan akan '
          'dihapus dari perangkat ini. Tindakan ini tidak dapat dibatalkan.\n\n'
          'Buat backup terlebih dahulu jika masih membutuhkan datanya.',
      confirmLabel: 'Hapus semua',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busy = true;
      _busyLabel = 'Menghapus data...';
    });
    try {
      final FinanceProvider finance = context.read<FinanceProvider>();
      final SettingsProvider settings = context.read<SettingsProvider>();
      final NavigatorState navigator = Navigator.of(context);
      await finance.wipeAllData();
      await settings.load();
      await NotificationService.instance.cancelAll();
      if (!mounted) return;
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<Widget>(builder: (_) => const OnboardingScreen()),
        (Route<dynamic> route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.error(context, 'Gagal menghapus data: $error');
    }
  }

  // --------------------------------------------------------------- security

  Future<void> _enablePin() async {
    final String? pin = await _askNewPin();
    if (pin == null || !mounted) return;
    await context.read<SettingsProvider>().setPin(pin);
    if (!mounted) return;
    AppSnackBar.success(context, 'PIN aplikasi aktif');
  }

  Future<void> _disablePin() async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Matikan PIN?',
      message: 'Kunci aplikasi akan dimatikan dan PIN dihapus dari perangkat.',
      confirmLabel: 'Matikan',
    );
    if (!confirmed || !mounted) return;
    await context.read<SettingsProvider>().removePin();
    if (!mounted) return;
    AppSnackBar.info(context, 'Kunci aplikasi dimatikan');
  }

  Future<String?> _askNewPin() {
    final TextEditingController pin = TextEditingController();
    final TextEditingController repeat = TextEditingController();
    String? error;

    return showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStatus) {
            void submit() {
              final String value = pin.text.trim();
              if (!PinService.isValid(value)) {
                setStatus(() => error = 'PIN harus 4-6 digit angka');
                return;
              }
              if (value != repeat.text.trim()) {
                setStatus(() => error = 'PIN tidak sama');
                return;
              }
              Navigator.of(dialogContext).pop(value);
            }

            return AlertDialog(
              title: const Text('Buat PIN'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'PIN baru',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: repeat,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Ulangi PIN',
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'PIN disimpan sebagai hash di perangkat ini dan tidak bisa '
                    'dipulihkan jika lupa.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(onPressed: submit, child: const Text('Aktifkan')),
              ],
            );
          },
        );
      },
    );
  }

  // -------------------------------------------------------------------- UI

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Terang';
      case ThemeMode.dark:
        return 'Gelap';
      case ThemeMode.system:
        return 'Mengikuti sistem';
    }
  }

  @override
  Widget build(BuildContext context) {
    final SettingsProvider settings = context.watch<SettingsProvider>();
    final ThemeData theme = Theme.of(context);
    final String? photo = settings.photoPath;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: Stack(
        children: <Widget>[
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            children: <Widget>[
              AppCard(
                child: Row(
                  children: <Widget>[
                    GestureDetector(
                      onTap: _pickPhoto,
                      child: Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.emeraldGradient,
                          image: photo != null
                              ? DecorationImage(
                                  image: StorageService.imageFrom(photo),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: photo == null
                            ? const Icon(
                                Icons.person_rounded,
                                size: 30,
                                color: AppColors.darkNavy,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            settings.nickname.isEmpty
                                ? 'Nama panggilan'
                                : settings.nickname,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Data lokal • tanpa akun',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Ubah nama',
                      onPressed: () => _editNickname(settings),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                    ),
                    if (photo != null)
                      IconButton(
                        tooltip: 'Hapus foto',
                        onPressed: () => settings.setPhotoPath(null),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.danger,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Tampilan'),
              AppCard(
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(Icons.dark_mode_rounded, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tema ${_themeLabel(settings.themeMode)}',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        textStyle: WidgetStateProperty.all(
                          theme.textTheme.labelSmall,
                        ),
                        side: WidgetStateProperty.all(
                          BorderSide(color: theme.colorScheme.outline),
                        ),
                      ),
                      segments: const <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text('Terang'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text('Gelap'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text('Sistem'),
                        ),
                      ],
                      selected: <ThemeMode>{settings.themeMode},
                      onSelectionChanged: (Set<ThemeMode> selection) =>
                          settings.setThemeMode(selection.first),
                    ),
                    const Divider(height: 26),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: settings.hideBalance,
                      onChanged: settings.setHideBalance,
                      title: const Text('Sembunyikan nominal'),
                      subtitle: const Text(
                        'Saldo di dashboard tampil sebagai titik',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Preferensi'),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: <Widget>[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.payments_rounded, size: 20),
                      title: const Text('Mata uang'),
                      subtitle: Text(
                        '${settings.currencySymbol.trim().isEmpty ? 'Tanpa simbol' : settings.currencySymbol.trim()} • nominal rupiah',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickCurrency(settings),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.calendar_month_rounded,
                        size: 20,
                      ),
                      title: const Text('Format tanggal'),
                      subtitle: Text(
                        AppDate.format(DateTime.now()),
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickDateFormat(settings),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Notifikasi'),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: settings.notifyTransactions,
                      onChanged: (bool value) =>
                          settings.toggleNotifications(transactions: value),
                      title: const Text('Pengingat mencatat transaksi'),
                      subtitle: Text(
                        'Setiap hari pukul ${settings.reminderLabel}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: settings.notifyBudget,
                      onChanged: (bool value) =>
                          settings.toggleNotifications(budget: value),
                      title: const Text('Pengingat periksa anggaran'),
                      subtitle: Text(
                        'Setiap hari pukul 20:00',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: settings.notifyWeekly,
                      onChanged: (bool value) =>
                          settings.toggleNotifications(weekly: value),
                      title: const Text('Evaluasi mingguan'),
                      subtitle: Text(
                        'Setiap Sabtu pukul 09:00',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: settings.notifyGoal,
                      onChanged: (bool value) =>
                          settings.toggleNotifications(goal: value),
                      title: const Text('Pengingat target tabungan'),
                      subtitle: Text(
                        'Setiap tanggal 1 pukul 10:00',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.alarm_rounded, size: 20),
                      title: const Text('Jam pengingat harian'),
                      trailing: Text(
                        settings.reminderLabel,
                        style: theme.textTheme.titleMedium,
                      ),
                      onTap: () => _pickReminderTime(settings),
                    ),
                    if (settings.anyNotificationEnabled)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _requestNotificationPermission,
                            icon: const Icon(
                              Icons.notifications_active_rounded,
                              size: 16,
                            ),
                            label: const Text('Izinkan notifikasi Android'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Data & backup'),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: <Widget>[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.table_view_rounded, size: 20),
                      title: const Text('Ekspor transaksi (CSV)'),
                      subtitle: Text(
                        'Bagikan file CSV ke aplikasi lain',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.ios_share_rounded, size: 18),
                      onTap: _busy ? null : _exportCsv,
                    ),
                    if (StorageService.canBackup) ...<Widget>[
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.backup_rounded, size: 20),
                        title: const Text('Buat backup database'),
                        subtitle: Text(
                          'Simpan seluruh data ke file .db',
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: const Icon(
                          Icons.ios_share_rounded,
                          size: 18,
                        ),
                        onTap: _busy ? null : _createBackup,
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.restore_rounded, size: 20),
                        title: const Text('Pulihkan dari file backup'),
                        subtitle: Text(
                          'Validasi file sebelum data diganti',
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _busy ? null : _restoreFromFile,
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.folder_rounded, size: 20),
                        title: const Text('Backup di perangkat'),
                        subtitle: Text(
                          'Lihat file backup lokal',
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _busy ? null : _showLocalBackups,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Keamanan'),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: settings.pinEnabled,
                  onChanged: (bool value) {
                    if (value) {
                      _enablePin();
                    } else {
                      _disablePin();
                    }
                  },
                  secondary: const Icon(Icons.lock_outline_rounded, size: 20),
                  title: const Text('Kunci aplikasi dengan PIN'),
                  subtitle: Text(
                    'Minta PIN setiap aplikasi dibuka',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Tentang'),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: <Widget>[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.info_outline_rounded, size: 20),
                      title: const Text('Versi aplikasi'),
                      trailing: Text(
                        '1.0.0 (1)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.shield_outlined, size: 20),
                      title: const Text('Kebijakan privasi'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<Widget>(
                          builder: (_) => const PrivacyPolicyScreen(),
                        ),
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.delete_forever_rounded,
                        size: 20,
                        color: AppColors.danger,
                      ),
                      title: const Text(
                        'Hapus seluruh data',
                        style: TextStyle(color: AppColors.danger),
                      ),
                      subtitle: Text(
                        'Transaksi, anggaran, target, dan pengaturan',
                        style: theme.textTheme.bodySmall,
                      ),
                      onTap: _busy ? null : _wipeAllData,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Monetra • Kelola Uang, Wujudkan Tujuan.',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ),
          if (_busy)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Column(
                children: <Widget>[
                  const LinearProgressIndicator(minHeight: 3),
                  Container(
                    width: double.infinity,
                    color: theme.colorScheme.surface,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      _busyLabel,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(letterSpacing: 1.1, fontWeight: FontWeight.w700),
      ),
    );
  }
}
