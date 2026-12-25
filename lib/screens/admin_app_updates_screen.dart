import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Admin Control Panel to push In-App APK updates to all 4 Flash2Mart apps:
/// Customer App, Delivery Partner App, Merchant App, and Admin App.
class AdminAppUpdatesScreen extends StatelessWidget {
  const AdminAppUpdatesScreen({super.key});

  static const List<Map<String, String>> _apps = [
    {'doc': 'customer_app', 'title': 'Customer App'},
    {'doc': 'delivery_app', 'title': 'Delivery Partner App'},
    {'doc': 'merchant_app', 'title': 'Merchant App'},
    {'doc': 'admin_app', 'title': 'Admin App'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: const Text(
          'Push App Updates (All 4 APKs)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        elevation: 0.5,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _apps.length,
        itemBuilder: (context, index) {
          final app = _apps[index];
          return _AppUpdateEditorCard(
            docId: app['doc']!,
            title: app['title']!,
          );
        },
      ),
    );
  }
}

class _AppUpdateEditorCard extends StatefulWidget {
  final String docId;
  final String title;

  const _AppUpdateEditorCard({
    required this.docId,
    required this.title,
  });

  @override
  State<_AppUpdateEditorCard> createState() => _AppUpdateEditorCardState();
}

class _AppUpdateEditorCardState extends State<_AppUpdateEditorCard> {
  final _versionCtrl = TextEditingController();
  final _buildCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _forceUpdate = false;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _versionCtrl.dispose();
    _buildCtrl.dispose();
    _urlCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pushUpdate() async {
    final messenger = ScaffoldMessenger.of(context);
    final int buildNum = int.tryParse(_buildCtrl.text.trim()) ?? 0;
    final String url = _urlCtrl.text.trim();
    if (buildNum <= 0 || url.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Enter a valid Build Number (> 0) and APK Download URL.'),
          backgroundColor: AppColors.accentRed,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('app_settings')
          .doc(widget.docId)
          .set({
        'latestVersion': _versionCtrl.text.trim().isEmpty
            ? '$buildNum.0.0'
            : _versionCtrl.text.trim(),
        'latestBuild': buildNum,
        'apkUrl': url,
        'releaseNotes': _notesCtrl.text.trim(),
        'forceUpdate': _forceUpdate,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      messenger.showSnackBar(
        SnackBar(
          content: Text('✅ ${widget.title} update v${_versionCtrl.text.trim()} pushed!'),
          backgroundColor: AppColors.accentGreen,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.accentRed),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('app_settings')
          .doc(widget.docId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!_loaded && snapshot.hasData && snapshot.data!.exists) {
          final d = snapshot.data!.data() as Map<String, dynamic>? ?? {};
          _versionCtrl.text = (d['latestVersion'] ?? '').toString();
          _buildCtrl.text = (d['latestBuild'] ?? '').toString();
          _urlCtrl.text = (d['apkUrl'] ?? '').toString();
          _notesCtrl.text = (d['releaseNotes'] ?? '').toString();
          _forceUpdate = d['forceUpdate'] == true;
          _loaded = true;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.android_rounded, color: Color(0xFF00875A), size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    widget.docId,
                    style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _versionCtrl,
                      decoration: InputDecoration(
                        labelText: 'Version (e.g. 2.0.0)',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _buildCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Build # (e.g. 2)',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _urlCtrl,
                decoration: InputDecoration(
                  labelText: 'GitHub Release Direct APK URL',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Release Notes (optional)',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Force Update (hide Later button)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                value: _forceUpdate,
                onChanged: (v) => setState(() => _forceUpdate = v),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _saving ? null : _pushUpdate,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.publish_rounded, size: 18),
                  label: Text(
                    'PUSH ${widget.title.toUpperCase()} UPDATE',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
