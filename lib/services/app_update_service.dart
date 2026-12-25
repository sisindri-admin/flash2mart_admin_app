import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Zero-cost In-App Update Checker backed by Firestore (`app_settings/admin_app`).
class AppUpdateService {
  static const MethodChannel _channel =
      MethodChannel('com.flash2mart.admin/app_info');
  static bool _checkedThisSession = false;

  static Future<Map<String, dynamic>> _getInstalledVersion() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (res != null) return res;
    } catch (_) {}
    return {'versionName': '1.0.0', 'buildNumber': 1};
  }

  static Future<void> _openExternalUrl(String url) async {
    try {
      await _channel.invokeMethod('openUrl', {'url': url});
    } catch (_) {}
  }

  static Future<void> checkForUpdate(
    BuildContext context, {
    bool forceCheck = false,
  }) async {
    if (_checkedThisSession && !forceCheck) return;
    _checkedThisSession = true;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('admin_app')
          .get()
          .timeout(const Duration(seconds: 4));

      if (!doc.exists || doc.data() == null) return;
      final data = doc.data()!;

      final int latestBuild = (data['latestBuild'] is num)
          ? (data['latestBuild'] as num).toInt()
          : int.tryParse((data['latestBuild'] ?? '').toString()) ?? 0;
      final String latestVersion = (data['latestVersion'] ?? '').toString().trim();
      final String apkUrl = (data['apkUrl'] ?? '').toString().trim();
      final String releaseNotes = (data['releaseNotes'] ?? '').toString().trim();
      final bool forceUpdate = data['forceUpdate'] == true;

      if (apkUrl.isEmpty || latestBuild <= 0) return;

      final installed = await _getInstalledVersion();
      final int currentBuild = (installed['buildNumber'] is num)
          ? (installed['buildNumber'] as num).toInt()
          : 1;
      final String currentVersion = (installed['versionName'] ?? '1.0.0').toString();

      if (latestBuild <= currentBuild) return;
      if (!context.mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: !forceUpdate,
        builder: (dCtx) => PopScope(
          canPop: !forceUpdate,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3E8FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.system_update_rounded,
                    color: Color(0xFF7C3AED),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Admin App Update!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'v$currentVersion → v${latestVersion.isNotEmpty ? latestVersion : latestBuild}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF7C3AED),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: Text(
              releaseNotes.isNotEmpty
                  ? releaseNotes
                  : 'New admin controls & bug fixes are ready. Tap Update Now to download the latest APK.',
              style: const TextStyle(fontSize: 13.5, height: 1.4, color: Color(0xFF475569)),
            ),
            actions: [
              if (!forceUpdate)
                TextButton(
                  onPressed: () => Navigator.pop(dCtx),
                  child: const Text(
                    'Later',
                    style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w700),
                  ),
                ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _openExternalUrl(apkUrl),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('UPDATE NOW', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      );
    } catch (_) {}
  }
}
