import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../data/services/backup_service.dart';
import '../../../../data/services/crypto_service.dart';
import '../../../../data/services/google_drive_service.dart';
import '../../../../data/services/security_service.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../core/l10n/app_strings.dart';
import '../../library/view_models/library_view_model.dart';
import '../view_models/settings_view_model.dart';

/// Settings page covering Appearance (Req 6), Encrypted Local & Google Drive
/// Backups (Req 6), Security & Encrypted Recovery Key (Req 6 & 7), Player Prefs (Req 3),
/// and App Version Info (Req 10).
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.settingsViewModel,
    required this.libraryViewModel,
  });

  final SettingsViewModel settingsViewModel;
  final LibraryViewModel libraryViewModel;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _securityService = SecurityService();
  final _backupService = BackupService();
  final _driveService = GoogleDriveService();

  bool _driveConnected = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _checkDriveConnection();
  }

  Future<void> _checkDriveConnection() async {
    final connected = await _driveService.isConnected();
    if (mounted) {
      setState(() => _driveConnected = connected);
    }
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<String?> _askPassword({
    required String title,
    required String label,
    bool confirm = false,
  }) async {
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    String? error;

    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: c1,
                obscureText: true,
                decoration: InputDecoration(labelText: label),
              ),
              if (confirm) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: c2,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'تأكيد كلمة المرور',
                  ),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (c1.text.length < 4) {
                  setDlgState(
                    () => error = 'يجب أن تكون كلمة المرور 4 أحرف على الأقل',
                  );
                  return;
                }
                if (confirm && c1.text != c2.text) {
                  setDlgState(() => error = 'كلمتا المرور غير متطابقتين');
                  return;
                }
                Navigator.pop(ctx, c1.text);
              },
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );
  }

  // --- Security & Recovery Key ---

  Future<void> _enableOrChangePassword() async {
    final status = widget.settingsViewModel.securityStatus;
    if (status.lockEnabled) {
      final current = await _askPassword(
        title: 'التحقق من كلمة المرور الحالية',
        label: 'كلمة المرور الحالية',
      );
      if (current == null) return;
      final ok = await _securityService.verifyPassword(current);
      if (!ok) {
        _showMessage('كلمة المرور الحالية غير صحيحة');
        return;
      }
    }

    final newPw = await _askPassword(
      title: status.lockEnabled ? 'تغيير كلمة المرور' : 'تعيين كلمة مرور للتطبيق',
      label: 'كلمة المرور الجديدة',
      confirm: true,
    );
    if (newPw == null) return;

    await _securityService.setPasswordLock(newPw);
    await widget.settingsViewModel.refreshSecurityStatus();
    _showMessage('تم حفظ قفل كلمة المرور بنجاح');
  }

  Future<void> _disablePasswordLock() async {
    final current = await _askPassword(
      title: 'إلغاء قفل التطبيق',
      label: 'أدخل كلمة المرور الحالية للتأكيد',
    );
    if (current == null) return;
    final ok = await _securityService.verifyPassword(current);
    if (!ok) {
      _showMessage('كلمة المرور غير صحيحة');
      return;
    }
    await _securityService.disableLock();
    await widget.settingsViewModel.refreshSecurityStatus();
    _showMessage('تم إلغاء قفل التطبيق');
  }

  Future<void> _generateAndDownloadRecoveryKey() async {
    final passphraseCtrl = TextEditingController();
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إنشاء مفتاح مرور احتياطي مشفر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'سيتم إنشاء ملف مفتاح استرداد مشفر (.rkey) يمكنك استخدامه لفتح التطبيق وتغيير كلمة المرور إذا نسيتها.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passphraseCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'عبارة حماية إضافية للملف (اختياري)',
                helperText: 'اتركه فارغاً للتشفير التلقائي بمفتاح الجهاز الآمن',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إنشاء وتنزيل'),
          ),
        ],
      ),
    );
    if (proceed != true) return;

    setState(() => _busy = true);
    try {
      final generated = await _securityService.generateEncryptedRecoveryKey(
        customPassphrase: passphraseCtrl.text,
      );
      final fileName = 'recovery_key_${generated.keyId}.rkey';
      final savedPath = await _saveBytesToUserLocation(
        bytes: generated.encryptedBytes,
        fileName: fileName,
        dialogTitle: 'حفظ مفتاح الاسترداد المشفر',
      );
      await widget.settingsViewModel.refreshSecurityStatus();
      if (savedPath != null) {
        _showMessage('تم حفظ مفتاح الاسترداد المشفر في: $savedPath');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _saveBytesToUserLocation({
    required List<int> bytes,
    required String fileName,
    required String dialogTitle,
  }) async {
    final data = Uint8List.fromList(bytes);
    final savedUri = await FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: data,
    );
    if (savedUri != null) {
      if (savedUri.scheme == 'file') {
        final path = savedUri.toFilePath();
        final file = File(path);
        if (!await file.exists()) {
          await file.writeAsBytes(data);
        }
        return path;
      }
      return savedUri.toString();
    }

    if (!Platform.isWindows) {
      final docs =
          await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
      final fallbackPath = p.join(docs.path, fileName);
      await File(fallbackPath).writeAsBytes(data);
      return fallbackPath;
    }
    return null;
  }

  // --- Local Encrypted Backup ---

  Future<void> _exportLocalBackup() async {
    final pw = await _askPassword(
      title: 'تشفير النسخة الاحتياطية المحلية',
      label: 'أدخل كلمة مرور لتشفير النسخة',
      confirm: true,
    );
    if (pw == null) return;

    setState(() => _busy = true);
    try {
      final encrypted = await _backupService.createEncryptedBackup(pw);
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final savedPath = await _saveBytesToUserLocation(
        bytes: encrypted,
        fileName: 'library_backup_$stamp.vault',
        dialogTitle: 'حفظ النسخة الاحتياطية المشفرة',
      );
      if (savedPath != null) {
        _showMessage('تم حفظ النسخة الاحتياطية المشفرة بنجاح');
      }
    } catch (e) {
      _showMessage('فشل إنشاء النسخة: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importLocalBackup() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'اختر ملف النسخة الاحتياطية المشفرة (.vault)',
      type: FileType.any,
    );
    final path = picked?.path;
    if (path == null) return;

    final pw = await _askPassword(
      title: 'فك تشفير النسخة الاحتياطية',
      label: 'أدخل كلمة مرور النسخة الاحتياطية',
    );
    if (pw == null) return;

    setState(() => _busy = true);
    try {
      final bytes = await File(path).readAsBytes();
      final count = await _backupService.restoreEncryptedBackup(bytes, pw);
      await widget.libraryViewModel.loadAll();
      _showMessage('تمت استعادة $count عنصر بنجاح');
    } on CryptoException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('فشل استيراد النسخة: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // --- Google Drive Encrypted Backup ---

  Future<void> _configureDriveOAuth() async {
    final settings = widget.settingsViewModel.settings;
    final idCtrl = TextEditingController(text: settings.googleDriveClientId);
    final secretCtrl = TextEditingController(
      text: settings.googleDriveClientSecret,
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعداد اتصال Google Drive'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'أدخل معرف عميل Google OAuth 2.0 (نوع Desktop / Installed App) لربط حسابك في Google Drive بشكل آمن.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: idCtrl,
              decoration: const InputDecoration(labelText: 'OAuth Client ID'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: secretCtrl,
              decoration: const InputDecoration(
                labelText: 'Client Secret (اختياري لـ PKCE)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await widget.settingsViewModel.updateDriveConfig(
        clientId: idCtrl.text.trim(),
        clientSecret: secretCtrl.text.trim(),
      );
      _showMessage('تم حفظ إعدادات Google Drive');
    }
  }

  Future<void> _connectDrive() async {
    final settings = widget.settingsViewModel.settings;
    if (settings.googleDriveClientId.trim().isEmpty) {
      await _configureDriveOAuth();
    }
    final clientId = widget.settingsViewModel.settings.googleDriveClientId;
    if (clientId.trim().isEmpty || !mounted) return;

    final s = AppStrings.of(context);
    var dialogOpen = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Google Drive'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(s.waitingBrowserAuth, textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await _driveService.cancelPendingSignIn();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.cancel),
          ),
        ],
      ),
    ).then((_) => dialogOpen = false);

    try {
      await _driveService.signIn(
        clientId: clientId,
        clientSecret: widget.settingsViewModel.settings.googleDriveClientSecret,
      );
      if (dialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      await _checkDriveConnection();
      _showMessage('تم ربط حساب Google Drive بنجاح');
    } catch (e) {
      if (dialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      _showMessage('$e');
    }
  }

  Future<void> _uploadEncryptedBackupToDrive() async {
    final settings = widget.settingsViewModel.settings;
    if (!_driveConnected) {
      await _connectDrive();
      if (!_driveConnected) return;
    }

    final pw = await _askPassword(
      title: 'تشفير النسخة قبل الرفع إلى Drive',
      label: 'كلمة مرور تشفير النسخة',
      confirm: true,
    );
    if (pw == null) return;

    setState(() => _busy = true);
    try {
      final encrypted = await _backupService.createEncryptedBackup(pw);
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final entry = await _driveService.uploadEncryptedBackup(
        encryptedBytes: encrypted,
        fileName: 'library_backup_$stamp.vault',
        clientId: settings.googleDriveClientId,
        clientSecret: settings.googleDriveClientSecret,
      );
      _showMessage('تم رفع النسخة المشفرة (${entry.name}) إلى Google Drive');
    } catch (e) {
      _showMessage('فشل الرفع إلى Drive: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreEncryptedBackupFromDrive() async {
    final settings = widget.settingsViewModel.settings;
    if (!_driveConnected) {
      await _connectDrive();
      if (!_driveConnected) return;
    }

    setState(() => _busy = true);
    List<DriveBackupEntry> backups;
    try {
      backups = await _driveService.listBackups(
        clientId: settings.googleDriveClientId,
        clientSecret: settings.googleDriveClientSecret,
      );
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      _showMessage('فشل جلب النسخ من Drive: $e');
      return;
    }
    if (mounted) setState(() => _busy = false);

    if (backups.isEmpty) {
      _showMessage('لا توجد نسخ احتياطية مشفرة على Google Drive');
      return;
    }

    if (!mounted) return;
    final selected = await showDialog<DriveBackupEntry>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اختر نسخة من Google Drive'),
        content: SizedBox(
          width: 420,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: backups.length,
            itemBuilder: (_, idx) {
              final b = backups[idx];
              return ListTile(
                leading: const Icon(Icons.cloud_download_rounded),
                title: Text(b.name),
                subtitle: Text(
                  b.modifiedTime != null
                      ? DateFormat('yyyy-MM-dd HH:mm').format(b.modifiedTime!)
                      : '',
                ),
                onTap: () => Navigator.pop(ctx, b),
              );
            },
          ),
        ),
      ),
    );
    if (selected == null) return;

    final pw = await _askPassword(
      title: 'فك تشفير نسخة Google Drive',
      label: 'أدخل كلمة مرور النسخة الاحتياطية',
    );
    if (pw == null) return;

    setState(() => _busy = true);
    try {
      final bytes = await _driveService.downloadBackup(
        fileId: selected.id,
        clientId: settings.googleDriveClientId,
        clientSecret: settings.googleDriveClientSecret,
      );
      final count = await _backupService.restoreEncryptedBackup(bytes, pw);
      await widget.libraryViewModel.loadAll();
      _showMessage('تمت استعادة $count عنصر من Google Drive بنجاح');
    } catch (e) {
      _showMessage('فشل الاستعادة من Drive: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsViewModel,
      builder: (context, _) {
        final settings = widget.settingsViewModel.settings;
        final security = widget.settingsViewModel.securityStatus;
        final version = widget.settingsViewModel.versionInfo;
        final s = AppStrings(settings.languageCode);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.settingsTitle,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                    children: [
                      // 1. Appearance & Language Settings
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.appearanceAndLanguage,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              SegmentedButton<ThemeMode>(
                                segments: [
                                  ButtonSegment(
                                    value: ThemeMode.system,
                                    icon: const Icon(
                                      Icons.brightness_auto_rounded,
                                    ),
                                    label: Text(s.themeSystem),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.light,
                                    icon: const Icon(Icons.light_mode_rounded),
                                    label: Text(s.themeLight),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.dark,
                                    icon: const Icon(Icons.dark_mode_rounded),
                                    label: Text(s.themeDark),
                                  ),
                                ],
                                selected: {settings.themeMode},
                                onSelectionChanged: (sel) => widget
                                    .settingsViewModel
                                    .updateThemeMode(sel.first),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    s.languageLabel,
                                    style: Theme.of(context).textTheme.bodyLarge,
                                  ),
                                  SegmentedButton<String>(
                                    segments: const [
                                      ButtonSegment(
                                        value: 'ar',
                                        label: Text('العربية'),
                                      ),
                                      ButtonSegment(
                                        value: 'en',
                                        label: Text('English'),
                                      ),
                                    ],
                                    selected: {settings.languageCode},
                                    onSelectionChanged: (sel) => widget
                                        .settingsViewModel
                                        .updateLanguageCode(sel.first),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(s.showAdultTitle),
                                subtitle: Text(s.showAdultSubtitle),
                                value: settings.showAdultContent,
                                onChanged: widget
                                    .settingsViewModel
                                    .updateShowAdultContent,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 2. Video Player Preference (Req 3)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مشغل فيديو الأنمي',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 10),
                              DropdownButtonFormField<VideoPlayerPreference>(
                                initialValue: settings.playerPreference,
                                decoration: const InputDecoration(
                                  labelText: 'المشغل الافتراضي عند فتح الحلقات',
                                ),
                                items: VideoPlayerPreference.values.map((pref) {
                                  return DropdownMenuItem(
                                    value: pref,
                                    child: Text(pref.arabicLabel),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    widget.settingsViewModel
                                        .updatePlayerPreference(val);
                                  }
                                },
                              ),
                              if (Platform.isWindows &&
                                  settings.playerPreference ==
                                      VideoPlayerPreference.externalCustom) ...[
                                const SizedBox(height: 12),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('مسار المشغل المخصص (.exe)'),
                                  subtitle: Text(
                                    settings.customPlayerPath.isNotEmpty
                                        ? settings.customPlayerPath
                                        : 'لم يتم اختيار ملف تنفيذي (مثل VLC أو MPV)',
                                  ),
                                  trailing: OutlinedButton(
                                    onPressed: () async {
                                      final picked = await FilePicker.pickFile(
                                        dialogTitle: 'اختر ملف المشغل (vlc.exe / mpv.exe)',
                                      );
                                      final path = picked?.path;
                                      if (path != null) {
                                        await widget.settingsViewModel
                                            .updatePlayerPreference(
                                              VideoPlayerPreference
                                                  .externalCustom,
                                              customPath: path,
                                            );
                                      }
                                    },
                                    child: const Text('اختيار'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 3. Security & Privacy + Encrypted Recovery Key (Req 6 & 7)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الأمان وحماية الخصوصية',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  security.lockEnabled
                                      ? Icons.lock_rounded
                                      : Icons.lock_open_rounded,
                                ),
                                title: Text(
                                  security.lockEnabled
                                      ? 'قفل التطبيق بكلمة مرور مفعّل'
                                      : 'قفل التطبيق غير مفعّل',
                                ),
                                subtitle: const Text(
                                  'تفعيل أو تعديل أو إلغاء كلمة مرور فتح التطبيق',
                                ),
                                trailing: Wrap(
                                  spacing: 8,
                                  children: [
                                    FilledButton.tonal(
                                      onPressed: _enableOrChangePassword,
                                      child: Text(
                                        security.lockEnabled
                                            ? 'تغيير الكلمة'
                                            : 'تفعيل القفل',
                                      ),
                                    ),
                                    if (security.lockEnabled)
                                      TextButton(
                                        onPressed: _disablePasswordLock,
                                        child: const Text('إلغاء القفل'),
                                      ),
                                  ],
                                ),
                              ),
                              if (security.lockEnabled) ...[
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  secondary: const Icon(
                                    Icons.fingerprint_rounded,
                                  ),
                                  title: const Text('الفتح بالبصمة / المصادقة الحيوية'),
                                  subtitle: Text(
                                    security.biometricsAvailable
                                        ? 'استخدام البصمة أو Windows Hello لفتح المكتبة'
                                        : 'المصادقة الحيوية غير متوفرة على هذا الجهاز',
                                  ),
                                  value: security.biometricsEnabled,
                                  onChanged: security.biometricsAvailable
                                      ? (val) async {
                                          await _securityService
                                              .setBiometricsEnabled(val);
                                          await widget.settingsViewModel
                                              .refreshSecurityStatus();
                                        }
                                      : null,
                                ),
                                const Divider(),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.vpn_key_rounded),
                                  title: const Text('مفتاح المرور الاحتياطي المشفر'),
                                  subtitle: Text(
                                    security.hasRecoveryKey
                                        ? 'يوجد مفتاح استرداد نشط. يمكنك إنشاء وتنزيل مفتاح جديد عند الحاجة.'
                                        : 'أنشئ مفتاح استرداد مشفر واحفظه لاسترجاع الدخول إذا نسيت كلمة المرور.',
                                  ),
                                  trailing: FilledButton.icon(
                                    onPressed: _generateAndDownloadRecoveryKey,
                                    icon: const Icon(Icons.download_rounded),
                                    label: const Text('إنشاء وتنزيل'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 4. Data & Encrypted Backups (Local & Google Drive) (Req 6)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'البيانات والنسخ الاحتياطي المشفر',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'يتم تشفير جميع النسخ الاحتياطية بخوارزمية AES-256-GCM قبل الحفظ المحلي أو الرفع إلى Google Drive.',
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  FilledButton.icon(
                                    onPressed: _exportLocalBackup,
                                    icon: const Icon(Icons.save_alt_rounded),
                                    label: const Text('حفظ نسخة محلية مشفرة'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _importLocalBackup,
                                    icon: const Icon(
                                      Icons.restore_page_rounded,
                                    ),
                                    label: const Text('استيراد نسخة محلية'),
                                  ),
                                ],
                              ),
                              const Divider(height: 28),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.add_to_drive_rounded),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Google Drive',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Chip(
                                    label: Text(
                                      _driveConnected ? 'متصل' : 'غير متصل',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: _configureDriveOAuth,
                                    icon: const Icon(Icons.tune_rounded),
                                    label: const Text('إعداد OAuth'),
                                  ),
                                  if (!_driveConnected)
                                    FilledButton.tonalIcon(
                                      onPressed: _connectDrive,
                                      icon: const Icon(Icons.login_rounded),
                                      label: const Text('ربط Google Drive'),
                                    )
                                  else
                                    TextButton.icon(
                                      onPressed: () async {
                                        await _driveService.disconnect();
                                        await _checkDriveConnection();
                                        _showMessage('تم فصل Google Drive');
                                      },
                                      icon: const Icon(Icons.logout_rounded),
                                      label: const Text('فصل الحساب'),
                                    ),
                                  FilledButton.icon(
                                    onPressed: _uploadEncryptedBackupToDrive,
                                    icon: const Icon(
                                      Icons.cloud_upload_rounded,
                                    ),
                                    label: const Text('رفع نسخة مشفرة لدرايف'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed:
                                        _restoreEncryptedBackupFromDrive,
                                    icon: const Icon(
                                      Icons.cloud_download_rounded,
                                    ),
                                    label: const Text('تحميل نسخة من درايف'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 5. App Version & Developer Information (Req 10 & Developer Attribution)
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.info_outline_rounded),
                              title: Text(s.versionInfoTitle),
                              subtitle: Text(
                                '${version.appName} • ${s.versionLabel(version.version)} (${version.buildNumber})',
                              ),
                              trailing: Chip(
                                label: Text(version.formattedVersion),
                              ),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.code_rounded),
                              title: Text(s.developerTitle),
                              subtitle: const Text(
                                'تطوير: اسكندر العبرات  •  Developed by Eskander AlObrat',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_busy)
                Container(
                  color: Colors.black38,
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        );
      },
    );
  }
}
