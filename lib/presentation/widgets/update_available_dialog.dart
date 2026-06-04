import 'package:dendro3/services/app_update_service.dart';
import 'package:flutter/material.dart';

// Couleurs de la charte (cf. download_button.dart / home_page.dart).
const Color _colorBlue1 = Color(0xFF598979);
const Color _colorGreen = Color(0xFF8AAC3E);
const Color _colorBeige = Color(0xFFF4F1E4);

/// Affiche le dialog "Mise à jour disponible" et orchestre le téléchargement +
/// l'installation de l'APK. Non bloquant : l'utilisateur peut choisir "Plus tard".
Future<void> showUpdateAvailableDialog(
  BuildContext context,
  AppUpdateService service,
  AppUpdateInfo info,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(service: service, info: info),
  );
}

class _UpdateDialog extends StatefulWidget {
  final AppUpdateService service;
  final AppUpdateInfo info;

  const _UpdateDialog({required this.service, required this.info});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _error;

  Future<void> _startUpdate() async {
    final url = widget.info.apkUrl;
    if (url == null || url.isEmpty) {
      setState(() => _error = "Lien de téléchargement indisponible.");
      return;
    }

    setState(() {
      _isDownloading = true;
      _error = null;
    });

    try {
      final file = await widget.service.downloadApk(url, (p) {
        if (mounted) setState(() => _progress = p);
      });
      await widget.service.installApk(file);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _error = "Échec de la mise à jour : $e";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isDownloading) {
      final percent = (_progress * 100).clamp(0, 100).toStringAsFixed(0);
      return AlertDialog(
        title: const Text('Téléchargement en cours'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: _progress == 0 ? null : _progress,
              backgroundColor: _colorBeige,
              valueColor: const AlwaysStoppedAnimation(_colorGreen),
            ),
            const SizedBox(height: 12),
            Text('$percent %'),
          ],
        ),
      );
    }

    // GeoNature (t_mobile_apps) ne stocke que le version_code ; le version_name
    // peut être absent. On retombe alors sur le code de version pour rester clair.
    final name = widget.info.versionName;
    final code = widget.info.versionCode;
    final String versionLabel = (name != null && name.trim().isNotEmpty)
        ? ' ($name)'
        : (code != null ? ' (version $code)' : '');

    return AlertDialog(
      title: const Text('Mise à jour disponible'),
      content: Text(
        _error ??
            "Une nouvelle version de l'application$versionLabel est disponible.\n\nVoulez-vous la télécharger et l'installer maintenant ?",
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Plus tard'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: _colorBlue1),
          onPressed: _startUpdate,
          child: const Text('Télécharger'),
        ),
      ],
    );
  }
}
