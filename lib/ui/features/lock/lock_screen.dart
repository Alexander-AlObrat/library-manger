import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../data/services/crypto_service.dart';
import '../../../../data/services/security_service.dart';

/// Protects app access with password, biometrics, and encrypted recovery passkey.
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.securityService,
    required this.status,
    required this.onUnlocked,
  });

  final SecurityService securityService;
  final SecurityStatus status;
  final Future<void> Function({required bool requirePasswordChange}) onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.status.mustChangePassword) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showForcePasswordChangeDialog();
      });
    } else if (widget.status.biometricsEnabled &&
        widget.status.biometricsAvailable) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _unlockWithBiometrics();
      });
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _unlockWithPassword() async {
    final pw = _passwordController.text;
    if (pw.isEmpty) {
      setState(() => _error = 'يرجى إدخال كلمة المرور');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final valid = await widget.securityService.verifyPassword(pw);
    if (!mounted) return;
    setState(() => _busy = false);

    if (valid) {
      await widget.onUnlocked(
        requirePasswordChange: widget.status.mustChangePassword,
      );
    } else {
      setState(() => _error = 'كلمة المرور غير صحيحة');
    }
  }

  Future<void> _unlockWithBiometrics() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await widget.securityService.authenticateWithBiometrics();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      await widget.onUnlocked(
        requirePasswordChange: widget.status.mustChangePassword,
      );
    }
  }

  Future<void> _unlockWithRecoveryKey() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'اختر ملف مفتاح الاسترداد المشفر (.rkey)',
        type: FileType.any,
      );
      if (picked == null || picked.path == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      final bytes = await File(picked.path!).readAsBytes();
      String? passphrase;
      if (widget.securityService.recoveryKeyRequiresPassphrase(bytes)) {
        if (!mounted) return;
        passphrase = await _askPassphraseDialog();
        if (passphrase == null) {
          if (mounted) setState(() => _busy = false);
          return;
        }
      }

      final ok = await widget.securityService.verifyAndConsumeRecoveryKey(
        bytes,
        customPassphrase: passphrase,
      );
      if (!mounted) return;
      setState(() => _busy = false);

      if (ok) {
        await _showForcePasswordChangeDialog();
      } else {
        setState(() => _error = 'مفتاح الاسترداد غير مطابق');
      }
    } on CryptoException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'تعذر قراءة مفتاح الاسترداد: $e';
        });
      }
    }
  }

  Future<String?> _askPassphraseDialog() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('عبارة حماية المفتاح'),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'أدخل عبارة فك تشفير مفتاح الاسترداد',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }

  Future<void> _showForcePasswordChangeDialog() async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ForcePasswordChangeDialog(
        securityService: widget.securityService,
      ),
    );
    if (changed == true && mounted) {
      await widget.onUnlocked(requirePasswordChange: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_rounded,
                        size: 40,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'المكتبة مقفلة',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'أدخل كلمة المرور أو استخدم البصمة للمتابعة',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscure,
                      onSubmitted: (_) => _unlockWithPassword(),
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        prefixIcon: const Icon(Icons.password_rounded),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                          ),
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(color: scheme.error, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _unlockWithPassword,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.lock_open_rounded),
                        label: const Text('فتح التطبيق'),
                      ),
                    ),
                    if (widget.status.biometricsEnabled &&
                        widget.status.biometricsAvailable) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _unlockWithBiometrics,
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: const Text('فتح بالبصمة / المصادقة الحيوية'),
                        ),
                      ),
                    ],
                    if (widget.status.hasRecoveryKey) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _busy ? null : _unlockWithRecoveryKey,
                        icon: const Icon(Icons.vpn_key_rounded),
                        label: const Text('نسيت كلمة المرور؟ استخدام مفتاح الاسترداد'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mandatory password change dialog triggered immediately after using a recovery key.
class ForcePasswordChangeDialog extends StatefulWidget {
  const ForcePasswordChangeDialog({super.key, required this.securityService});

  final SecurityService securityService;

  @override
  State<ForcePasswordChangeDialog> createState() =>
      _ForcePasswordChangeDialogState();
}

class _ForcePasswordChangeDialogState extends State<ForcePasswordChangeDialog> {
  final _newPwController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _newPwController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final pw = _newPwController.text;
    final confirm = _confirmController.text;
    if (pw.length < 4) {
      setState(() => _error = 'يجب أن تكون كلمة المرور 4 أحرف على الأقل');
      return;
    }
    if (pw != confirm) {
      setState(() => _error = 'كلمتا المرور غير متطابقتين');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    await widget.securityService.setPasswordLock(pw);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تغيير كلمة المرور مطلوب'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'تم فتح التطبيق باستخدام مفتاح الاسترداد الاحتياطي. يرجى تعيين كلمة مرور جديدة قبل المتابعة.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _newPwController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('حفظ كلمة المرور الجديدة'),
        ),
      ],
    );
  }
}
