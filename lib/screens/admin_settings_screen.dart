import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/app_colors.dart';
import '../utils/parse_utils.dart';
import 'admin_app_updates_screen.dart';

class AdminSettingsScreen extends StatefulWidget {
  final bool showAppBar;
  const AdminSettingsScreen({super.key, this.showAppBar = true});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _deliveryFeeCtrl = TextEditingController();
  final _freeThresholdCtrl = TextEditingController();
  final _handlingFeeCtrl = TextEditingController();
  final _surgeFeeCtrl = TextEditingController();
  final _surgeAlertTextCtrl = TextEditingController();
  final _perKmRateCtrl = TextEditingController();
  final _radiusCtrl = TextEditingController();
  final _commissionCtrl = TextEditingController();

  bool _isSurgeActive = false;
  String _surgeType = 'rain';
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _deliveryFeeCtrl.dispose();
    _freeThresholdCtrl.dispose();
    _handlingFeeCtrl.dispose();
    _surgeFeeCtrl.dispose();
    _surgeAlertTextCtrl.dispose();
    _perKmRateCtrl.dispose();
    _radiusCtrl.dispose();
    _commissionCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings(BuildContext context) async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await FirebaseFirestore.instance.collection('app_settings').doc('pricing').set({
        'deliveryFee': ParseUtils.toDouble(_deliveryFeeCtrl.text, 25),
        'freeDeliveryThreshold': ParseUtils.toDouble(_freeThresholdCtrl.text, 199),
        'handlingFee': ParseUtils.toDouble(_handlingFeeCtrl.text, 5),
        'surgeFee': ParseUtils.toDouble(_surgeFeeCtrl.text, 10),
        'isSurgeActive': _isSurgeActive,
        'surgeType': _surgeType,
        'surgeAlertText': _surgeAlertTextCtrl.text.trim(),
        'riderPerKmRate': ParseUtils.toDouble(_perKmRateCtrl.text, 8),
        'deliveryRadiusKm': ParseUtils.toDouble(_radiusCtrl.text, 7),
        'adminCommissionPercent': ParseUtils.toDouble(_commissionCtrl.text, 10),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      messenger.showSnackBar(
        const SnackBar(content: Text('✅ Live Pricing & Delivery Settings updated!'), backgroundColor: AppColors.accentGreen),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Save error: $e'), backgroundColor: AppColors.accentRed));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Live Pricing & Surge Settings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              backgroundColor: Colors.white,
              foregroundColor: AppColors.textDark,
              elevation: 0.5,
            )
          : null,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('app_settings').doc('pricing').snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting && !_loaded) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryPurple));
          }

          if (!_loaded) {
            final d = (snap.hasData && snap.data!.exists)
                ? (snap.data!.data() as Map<String, dynamic>? ?? {})
                : <String, dynamic>{};
            _deliveryFeeCtrl.text = ParseUtils.toDouble(d['deliveryFee'], 25).toStringAsFixed(0);
            _freeThresholdCtrl.text = ParseUtils.toDouble(d['freeDeliveryThreshold'], 199).toStringAsFixed(0);
            _handlingFeeCtrl.text = ParseUtils.toDouble(d['handlingFee'], 5).toStringAsFixed(0);
            _surgeFeeCtrl.text = ParseUtils.toDouble(d['surgeFee'], 10).toStringAsFixed(0);
            _surgeAlertTextCtrl.text = (d['surgeAlertText'] ?? '').toString();
            _perKmRateCtrl.text = ParseUtils.toDouble(d['riderPerKmRate'], 8).toStringAsFixed(0);
            _radiusCtrl.text = ParseUtils.toDouble(d['deliveryRadiusKm'], 7).toStringAsFixed(1);
            _commissionCtrl.text = ParseUtils.toDouble(d['adminCommissionPercent'], 10).toStringAsFixed(1);
            _isSurgeActive = d['isSurgeActive'] == true;
            final st = (d['surgeType'] ?? 'rain').toString().toLowerCase();
            _surgeType = (st == 'peak' || st == 'custom') ? st : 'rain';
            _loaded = true;
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Delivery & Fee Configuration', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 12),
                    _field(_deliveryFeeCtrl, 'Standard Delivery Fee (₹)'),
                    _field(_freeThresholdCtrl, 'Free Delivery Above (₹)'),
                    _field(_handlingFeeCtrl, 'Platform Handling Fee (₹)'),
                    _field(_perKmRateCtrl, 'Delivery Partner Per-KM Rate (₹/km)'),
                    _field(_radiusCtrl, 'Store Delivery Radius (km)'),
                    _field(_commissionCtrl, 'Admin Commission (%)'),
                    const Divider(height: 22),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Rain / Peak Surge Alert & Fee', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text('Shows live surge banner on Delivery Partner Home & adds extra surge pay', style: TextStyle(fontSize: 11.5)),
                      value: _isSurgeActive,
                      activeThumbColor: AppColors.accentOrange,
                      onChanged: (v) => setState(() => _isSurgeActive = v),
                    ),
                    if (_isSurgeActive) ...[
                      const SizedBox(height: 6),
                      const Text('Surge Type', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('🌧️ Rain Surge'),
                            selected: _surgeType == 'rain',
                            onSelected: (_) => setState(() => _surgeType = 'rain'),
                          ),
                          ChoiceChip(
                            label: const Text('⚡ Peak Surge'),
                            selected: _surgeType == 'peak',
                            onSelected: (_) => setState(() => _surgeType = 'peak'),
                          ),
                          ChoiceChip(
                            label: const Text('🎉 Custom Surge'),
                            selected: _surgeType == 'custom',
                            onSelected: (_) => setState(() => _surgeType = 'custom'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _field(_surgeFeeCtrl, 'Extra Surge Per Order (₹)'),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: _surgeAlertTextCtrl,
                          decoration: InputDecoration(
                            labelText: 'Surge Alert Sentence (optional)',
                            hintText: _surgeType == 'rain'
                                ? 'Rain Surge Active! Earn ₹${_surgeFeeCtrl.text.isEmpty ? '10' : _surgeFeeCtrl.text} extra per order'
                                : 'Peak Surge Active! Earn ₹${_surgeFeeCtrl.text.isEmpty ? '10' : _surgeFeeCtrl.text} extra per order',
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _saving ? null : () => _saveSettings(context),
                        icon: _saving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.save_rounded),
                        label: const Text('SAVE LIVE SETTINGS', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminAppUpdatesScreen()),
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Color(0xFFECFDF5),
                        child: Icon(Icons.system_update_rounded, color: Color(0xFF00875A)),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Manage App Updates (All 4 APKs)',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Push new GitHub APK version & force update flags',
                              style: TextStyle(fontSize: 11.5, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios_rounded, size: 15, color: Color(0xFF00875A)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }
}
