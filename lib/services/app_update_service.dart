import 'dart:io';

import 'package:dendro3/config/config.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Résultat de la vérification de mise à jour de l'application mobile dendro3.
class AppUpdateInfo {
  final bool updateAvailable;

  /// Vrai si la vérification a échoué (réseau / serveur indisponible). Permet à un
  /// déclenchement manuel d'afficher "impossible de vérifier" plutôt que "à jour".
  final bool checkFailed;
  final String? versionName;
  final int? versionCode;
  final String? apkUrl;

  const AppUpdateInfo({
    required this.updateAvailable,
    this.checkFailed = false,
    this.versionName,
    this.versionCode,
    this.apkUrl,
  });

  /// Pas de mise à jour proposée (aucune version supérieure).
  factory AppUpdateInfo.none() => const AppUpdateInfo(updateAvailable: false);

  /// Échec non bloquant de la vérification.
  factory AppUpdateInfo.failed() =>
      const AppUpdateInfo(updateAvailable: false, checkFailed: true);
}

/// Service de mise à jour de l'application : interroge GeoNature (via la route
/// publique du module PSDRF `/psdrf/mobile-app`), compare le versionCode distant
/// au versionCode local, télécharge puis lance l'installation de l'APK.
///
/// La vérification est NON BLOQUANTE : en cas d'erreur réseau / serveur
/// indisponible, on logue et on ne propose simplement pas de mise à jour.
/// Fonctionnalité ciblée Android uniquement (no-op propre sur iOS).
class AppUpdateService {
  final String apiBase = Config.apiBase;

  Future<AppUpdateInfo> checkForUpdate() async {
    // iOS / autres plateformes : pas d'installation d'APK -> no-op.
    if (!Platform.isAndroid) return AppUpdateInfo.none();

    try {
      final response = await Dio().get("$apiBase/psdrf/mobile-app");
      final data = response.data as Map<String, dynamic>;

      // version_code est renvoyé sous forme de chaîne -> comparer en int.
      final serverVersionCode = int.tryParse('${data['version_code']}') ?? 0;

      final packageInfo = await PackageInfo.fromPlatform();
      final localVersionCode = int.tryParse(packageInfo.buildNumber) ?? 0;

      final updateAvailable = serverVersionCode > localVersionCode;
      return AppUpdateInfo(
        updateAvailable: updateAvailable,
        versionName: data['version_name'] as String?,
        versionCode: serverVersionCode,
        apkUrl: data['apk_url'] as String?,
      );
    } catch (e) {
      // Non bloquant : la MAJ est optionnelle, on n'empêche jamais l'usage de l'app.
      print('AppUpdateService.checkForUpdate a échoué (ignoré): $e');
      return AppUpdateInfo.failed();
    }
  }

  /// Télécharge l'APK dans le cache temporaire et notifie la progression (0.0 -> 1.0).
  Future<File> downloadApk(
      String url, void Function(double progress) onProgress) async {
    final dir = await getTemporaryDirectory();
    final savePath = '${dir.path}/dendro3-update.apk';

    // Supprime un éventuel APK précédent pour éviter d'installer une vieille version.
    final previous = File(savePath);
    if (await previous.exists()) {
      await previous.delete();
    }

    await Dio().download(
      url,
      savePath,
      onReceiveProgress: (received, total) {
        if (total > 0) onProgress(received / total);
      },
    );
    return File(savePath);
  }

  /// Lance l'installeur système Android sur l'APK téléchargé.
  Future<void> installApk(File file) async {
    if (!Platform.isAndroid) return; // iOS : no-op propre.

    final result = await OpenFilex.open(
      file.path,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      throw Exception('Installation impossible : ${result.message}');
    }
  }
}

final appUpdateServiceProvider =
    Provider<AppUpdateService>((ref) => AppUpdateService());

/// Garde-fou : la vérification ne doit s'exécuter qu'une seule fois par session
/// (HomePage peut être reconstruit plusieurs fois).
final appUpdateCheckedProvider = StateProvider<bool>((ref) => false);
