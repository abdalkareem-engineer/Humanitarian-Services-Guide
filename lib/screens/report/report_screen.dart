import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../services/firestore_service.dart';
import '../../models/service_model.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/language_toggle_button.dart';
import '../../widgets/sign_out_button.dart';
import '../../widgets/offline_banner.dart';

/// Report screen: lets a signed-in user file a report against an
/// existing service — a status update ("not working"), a wrong
/// location flag, or a "does not exist" flag — matching the Report
/// Service mockup from the project report.
///
/// If [preselectedService] is provided (e.g. tapping "Report" from a
/// service's popup on the map), that service is chosen automatically
/// and the picker is skipped.
class ReportScreen extends StatefulWidget {
  final ServiceModel? preselectedService;

  const ReportScreen({super.key, this.preselectedService});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestoreService = FirestoreService();
  final _descriptionController = TextEditingController();

  ServiceModel? _selectedService;
  String? _selectedReportType;
  bool _isSubmitting = false;

  static const _primaryBlue = Color(0xFF1565C0);

  @override
  void initState() {
    super.initState();
    _selectedService = widget.preselectedService;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  List<_ReportTypeOption> _buildReportTypes(AppLocalizations l10n) {
    return [
      _ReportTypeOption('not_working', l10n.reportTypeNotWorking, Icons.cancel, Colors.red),
      _ReportTypeOption('wrong_location', l10n.reportTypeWrongLocation, Icons.location_off, Colors.orange),
      _ReportTypeOption('does_not_exist', l10n.reportTypeDoesNotExist, Icons.delete_outline, Colors.grey.shade700),
    ];
  }

  Future<void> _submit(AppLocalizations l10n) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedService == null) {
      _showMessage(l10n.pleaseSelectService, isError: true);
      return;
    }
    if (_selectedReportType == null) {
      _showMessage(l10n.pleaseSelectReportType, isError: true);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // AuthGate guarantees a signed-in user here.

    setState(() => _isSubmitting = true);
    try {
      await _firestoreService.submitReport(
        serviceId: _selectedService!.id,
        reportType: _selectedReportType!,
        description: _descriptionController.text.trim(),
        reportedBy: user.uid,
      );
      if (!mounted) return;

      // Same story as Add Service: the write above already "succeeded"
      // even if we're offline, thanks to Firestore's built-in local
      // write queue. This check only decides which message to show.
      final connectivity = await Connectivity().checkConnectivity();
      final isOffline = connectivity.every((r) => r == ConnectivityResult.none);
      _showMessage(
        isOffline ? l10n.reportSubmittedOffline : l10n.reportSubmittedSuccess,
        isError: false,
      );
      _resetForm();
    } on Exception catch (_) {
      if (!mounted) return;
      _showMessage(l10n.genericError, isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _resetForm() {
    _descriptionController.clear();
    setState(() {
      // Keep the preselected service (if any) so reporting again on
      // the same service doesn't require picking it a second time.
      _selectedService = widget.preselectedService;
      _selectedReportType = null;
    });
  }

  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reportTypes = _buildReportTypes(l10n);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabReport),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageToggleButton(),
          ),
          const SignOutButton(),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildLabel(l10n.selectService),
                      const SizedBox(height: 8),
                      // If we arrived here from a service's own detail popup
                      // (widget.preselectedService != null), the user has
                      // already told us which service this report is about —
                      // showing an editable dropdown at that point would let
                      // them second-guess or accidentally change it. Instead
                      // we show it as a fixed label and skip the picker.
                      widget.preselectedService != null
                          ? _buildFixedServiceLabel(widget.preselectedService!)
                          : _buildServicePicker(l10n),
                      const SizedBox(height: 24),
                      _buildLabel(l10n.reportType),
                      const SizedBox(height: 12),
                      _buildReportTypePicker(reportTypes),
                      const SizedBox(height: 24),
                      _buildLabel(l10n.description),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: l10n.descriptionHint,
                          filled: true,
                          fillColor: Colors.white,
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : () => _submit(l10n),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryBlue,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                )
                              : Text(
                                  l10n.submitReport,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0D2B4E)),
    );
  }

  Widget _buildFixedServiceLabel(ServiceModel service) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Icon(Icons.place, color: _primaryBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              service.serviceName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicePicker(AppLocalizations l10n) {
    return StreamBuilder<List<ServiceModel>>(
      stream: _firestoreService.getServicesStreamWithCache(),
      builder: (context, snapshot) {
        final services = snapshot.data ?? [];

        // Keep the dropdown's value in sync if the preselected service
        // hasn't arrived in the stream yet on first build.
        final currentValue = services.any((s) => s.id == _selectedService?.id) ? _selectedService : null;

        return DropdownButtonFormField<ServiceModel>(
          initialValue: currentValue,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          hint: Text(l10n.chooseService),
          items: services
              .map((service) => DropdownMenuItem(
                    value: service,
                    child: Text(service.serviceName, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (service) => setState(() => _selectedService = service),
          validator: (value) => value == null ? l10n.pleaseSelectService : null,
        );
      },
    );
  }

  Widget _buildReportTypePicker(List<_ReportTypeOption> reportTypes) {
    return Row(
      children: reportTypes.map((type) {
        final isSelected = _selectedReportType == type.id;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: GestureDetector(
              onTap: () => setState(() => _selectedReportType = type.id),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? type.color.withValues(alpha: 0.15) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? type.color : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(type.icon, color: type.color, size: 24),
                    const SizedBox(height: 6),
                    Text(
                      type.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ReportTypeOption {
  final String id;
  final String label;
  final IconData icon;
  final Color color;

  _ReportTypeOption(this.id, this.label, this.icon, this.color);
}