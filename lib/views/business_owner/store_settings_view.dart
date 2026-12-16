import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/store_settings_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/store_settings_provider.dart';

class StoreSettingsView extends StatefulWidget {
  const StoreSettingsView({super.key});

  @override
  State<StoreSettingsView> createState() => _StoreSettingsViewState();
}

class _StoreSettingsViewState extends State<StoreSettingsView> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _hoursController = TextEditingController();
  final _deadlineController = TextEditingController();
  final _gcashNameController = TextEditingController();
  final _gcashNumberController = TextEditingController();
  final _gcashQrController = TextEditingController();
  final _maribankNameController = TextEditingController();
  final _maribankNumberController = TextEditingController();
  final _maribankQrController = TextEditingController();
  List<DeliveryZone> _zones = [];
  bool _fieldsInitialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final businessId = auth.currentBusiness?.businessId;
      if (auth.isBusinessOwner && businessId != null) {
        context.read<StoreSettingsProvider>().bindBusiness(businessId);
      }
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _hoursController.dispose();
    _deadlineController.dispose();
    _gcashNameController.dispose();
    _gcashNumberController.dispose();
    _gcashQrController.dispose();
    _maribankNameController.dispose();
    _maribankNumberController.dispose();
    _maribankQrController.dispose();
    super.dispose();
  }

  void _initializeFields(StoreSettingsModel settings) {
    _addressController.text = settings.storeAddress;
    _hoursController.text = settings.storeHours;
    _deadlineController.text = settings.payByDeadlineText;
    _gcashNameController.text = settings.gcashAccountName;
    _gcashNumberController.text = settings.gcashNumber;
    _gcashQrController.text = settings.gcashQrUrl;
    _maribankNameController.text = settings.maribankAccountName;
    _maribankNumberController.text = settings.maribankNumber;
    _maribankQrController.text = settings.maribankQrUrl;
    _zones = List.of(settings.deliveryZones);
    _fieldsInitialized = true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final businessId = auth.currentBusiness?.businessId;
    if (!auth.isBusinessOwner || businessId == null) {
      _showMessage('Only the business owner can edit store settings.');
      return;
    }

    final current = context.read<StoreSettingsProvider>().settings;
    final updated = current.copyWith(
      storeAddress: _addressController.text.trim(),
      storeHours: _hoursController.text.trim(),
      payByDeadlineText: _deadlineController.text.trim(),
      gcashAccountName: _gcashNameController.text.trim(),
      gcashNumber: _gcashNumberController.text.trim(),
      gcashQrUrl: _gcashQrController.text.trim(),
      maribankAccountName: _maribankNameController.text.trim(),
      maribankNumber: _maribankNumberController.text.trim(),
      maribankQrUrl: _maribankQrController.text.trim(),
      deliveryZones: _zones,
    );

    setState(() => _saving = true);
    final saved = await context.read<StoreSettingsProvider>().saveSettings(
      StoreSettingsModel(
        businessId: businessId,
        storeAddress: updated.storeAddress,
        storeHours: updated.storeHours,
        payByDeadlineText: updated.payByDeadlineText,
        gcashAccountName: updated.gcashAccountName,
        gcashNumber: updated.gcashNumber,
        gcashQrUrl: updated.gcashQrUrl,
        maribankAccountName: updated.maribankAccountName,
        maribankNumber: updated.maribankNumber,
        maribankQrUrl: updated.maribankQrUrl,
        depositType: updated.depositType,
        depositValue: updated.depositValue,
        codCancelCutoffHours: updated.codCancelCutoffHours,
        cashHoldHours: updated.cashHoldHours,
        onlineProofHoldHours: updated.onlineProofHoldHours,
        proofResubmitHours: updated.proofResubmitHours,
        cashAbuseThreshold: updated.cashAbuseThreshold,
        cashAbuseWindowDays: updated.cashAbuseWindowDays,
        deliveryZones: _zones,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    _showMessage(
      saved
          ? 'Store settings saved.'
          : context.read<StoreSettingsProvider>().errorMessage ??
                'Could not save store settings.',
    );
  }

  Future<void> _editZone([DeliveryZone? zone]) async {
    final result = await showDialog<DeliveryZone>(
      context: context,
      builder: (_) => _DeliveryZoneDialog(zone: zone),
    );
    if (result == null || !mounted) return;
    setState(() {
      final index = _zones.indexWhere((item) => item.id == result.id);
      if (index == -1) {
        _zones = [..._zones, result];
      } else {
        _zones = [
          for (var i = 0; i < _zones.length; i++)
            if (i == index) result else _zones[i],
        ];
      }
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settingsProvider = context.watch<StoreSettingsProvider>();
    final settings = settingsProvider.settings;
    if (!_fieldsInitialized && !settingsProvider.isLoading) {
      _initializeFields(settings);
    }

    if (!auth.isBusinessOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Store Settings')),
        body: const Center(
          child: Text('Only the business owner can view these settings.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Store Settings')),
      body: settingsProvider.isLoading && !_fieldsInitialized
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Store information',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _field(_addressController, 'Store address'),
                  _field(_hoursController, 'Store hours'),
                  _field(_deadlineController, 'Pay-by deadline'),
                  const SizedBox(height: 20),
                  Text(
                    'Payment accounts',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Online transfers stay unavailable to renters until the account name and number are both real values.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  _field(_gcashNameController, 'GCash account name'),
                  _field(_gcashNumberController, 'GCash account number'),
                  _field(
                    _gcashQrController,
                    'GCash QR image URL',
                    required: false,
                  ),
                  const SizedBox(height: 8),
                  _field(_maribankNameController, 'Maribank account name'),
                  _field(_maribankNumberController, 'Maribank account number'),
                  _field(
                    _maribankQrController,
                    'Maribank QR image URL',
                    required: false,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Delivery zones',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Add delivery zone',
                        onPressed: _editZone,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  if (_zones.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No delivery zones. Delivery is unavailable.',
                      ),
                    ),
                  ..._zones.map(
                    (zone) => Card(
                      child: ListTile(
                        title: Text(zone.city),
                        subtitle: Text(
                          '${zone.province.isEmpty ? 'Any province' : zone.province} · ₱${zone.fee.toStringAsFixed(0)}',
                        ),
                        leading: Switch(
                          value: zone.isEnabled,
                          onChanged: (enabled) => setState(() {
                            _zones = _zones
                                .map(
                                  (item) => item.id == zone.id
                                      ? item.copyWith(isEnabled: enabled)
                                      : item,
                                )
                                .toList();
                          }),
                        ),
                        trailing: Wrap(
                          children: [
                            IconButton(
                              tooltip: 'Edit ${zone.city}',
                              onPressed: () => _editZone(zone),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Remove ${zone.city}',
                              onPressed: () => setState(
                                () => _zones.removeWhere(
                                  (item) => item.id == zone.id,
                                ),
                              ),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save settings'),
                  ),
                  if (settingsProvider.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      settingsProvider.errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        validator: required
            ? (value) =>
                  value == null || value.trim().isEmpty ? 'Enter $label.' : null
            : null,
      ),
    );
  }
}

class _DeliveryZoneDialog extends StatefulWidget {
  final DeliveryZone? zone;

  const _DeliveryZoneDialog({this.zone});

  @override
  State<_DeliveryZoneDialog> createState() => _DeliveryZoneDialogState();
}

class _DeliveryZoneDialogState extends State<_DeliveryZoneDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cityController;
  late final TextEditingController _provinceController;
  late final TextEditingController _feeController;

  @override
  void initState() {
    super.initState();
    _cityController = TextEditingController(text: widget.zone?.city ?? '');
    _provinceController = TextEditingController(
      text: widget.zone?.province ?? '',
    );
    _feeController = TextEditingController(
      text: widget.zone?.fee.toStringAsFixed(0) ?? '',
    );
  }

  @override
  void dispose() {
    _cityController.dispose();
    _provinceController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final city = _cityController.text.trim();
    Navigator.pop(
      context,
      DeliveryZone(
        id: widget.zone?.id ?? const Uuid().v4(),
        city: city,
        province: _provinceController.text.trim(),
        fee: double.parse(_feeController.text.trim()),
        isEnabled: widget.zone?.isEnabled ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.zone == null ? 'Add delivery zone' : 'Edit zone'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _cityController,
              decoration: const InputDecoration(
                labelText: 'City / municipality',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a city or municipality.'
                  : null,
            ),
            TextFormField(
              controller: _provinceController,
              decoration: const InputDecoration(
                labelText: 'Province (optional)',
              ),
            ),
            TextFormField(
              controller: _feeController,
              decoration: const InputDecoration(labelText: 'Delivery fee (₱)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                final fee = double.tryParse(value?.trim() ?? '');
                return fee == null || fee < 0
                    ? 'Enter a valid non-negative fee.'
                    : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
