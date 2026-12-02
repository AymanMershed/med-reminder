import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../app/constants/app_colors.dart';
import '../../controllers/medicine_controller.dart';
import '../../data/models/medicine_model.dart';
import '../../data/models/schedule_model.dart';
import '../../data/repositories/medicine_repository.dart';
import '../../utils/date_time_utils.dart';
import '../../widgets/common/app_card.dart';

/// Clean, sectioned form for adding or editing a medicine and its schedule.
class MedicineFormView extends StatefulWidget {
  const MedicineFormView({super.key});

  @override
  State<MedicineFormView> createState() => _MedicineFormViewState();
}

class _MedicineFormViewState extends State<MedicineFormView> {
  final _formKey = GlobalKey<FormState>();
  final MedicineController _controller = Get.find<MedicineController>();
  final MedicineRepository _medicineRepo = MedicineRepository();

  final _nameCtrl = TextEditingController();
  final _genericCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController(text: '1');
  final _instructionsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _stockCtrl = TextEditingController(text: '30');
  final _thresholdCtrl = TextEditingController(text: '5');
  final _intervalCtrl = TextEditingController(text: '8');

  int? _editingId;
  MedicineForm _selectedForm = MedicineForm.tablet;
  String _dosageUnit = 'unit_tablet'.tr;
  String? _imagePath;
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  bool _isActive = true;

  ScheduleType _scheduleType = ScheduleType.once;
  List<int> _daysOfWeek = [1, 2, 3, 4, 5, 6, 7];
  List<TimeOfDay> _times = [const TimeOfDay(hour: 8, minute: 0)];

  bool _isSaving = false;

  final List<String> _unitKeys = const [
    'unit_tablet',
    'unit_capsule',
    'unit_ml',
    'unit_drop',
    'unit_puff',
    'unit_unit',
    'unit_mg',
    'unit_application',
  ];

  @override
  void initState() {
    super.initState();
    _editingId = Get.arguments as int?;
    if (_editingId != null) {
      _loadExisting(_editingId!);
    }
  }

  Future<void> _loadExisting(int id) async {
    final med = await _medicineRepo.getById(id);
    final sched = await _controller.getScheduleForMedicine(id);
    if (med == null || !mounted) return;

    setState(() {
      _nameCtrl.text = med.name;
      _genericCtrl.text = med.genericName ?? '';
      _dosageCtrl.text = med.dosage == med.dosage.roundToDouble()
          ? med.dosage.toInt().toString()
          : med.dosage.toString();
      _dosageUnit = med.dosageUnit;
      _instructionsCtrl.text = med.instructions ?? '';
      _notesCtrl.text = med.notes ?? '';
      _stockCtrl.text = med.stockQuantity == med.stockQuantity.roundToDouble()
          ? med.stockQuantity.toInt().toString()
          : med.stockQuantity.toString();
      _thresholdCtrl.text =
          med.stockThreshold == med.stockThreshold.roundToDouble()
              ? med.stockThreshold.toInt().toString()
              : med.stockThreshold.toString();
      _selectedForm = med.form;
      _imagePath = med.imagePath;
      _startDate = med.startDate;
      _endDate = med.endDate;
      _isActive = med.isActive;

      if (sched != null) {
        _scheduleType = sched.scheduleType;
        _daysOfWeek = List<int>.from(sched.daysOfWeek);
        if (sched.intervalHours != null) {
          _intervalCtrl.text = '${sched.intervalHours}';
        }
        if (sched.times.isNotEmpty) {
          _times = sched.times
              .map((t) => TimeOfDay(hour: t.hour, minute: t.minute))
              .toList();
        }
      }
    });
  }

  void _onScheduleTypeChanged(ScheduleType type) {
    setState(() {
      _scheduleType = type;
      switch (type) {
        case ScheduleType.once:
          _times = [const TimeOfDay(hour: 8, minute: 0)];
          break;
        case ScheduleType.twice:
          _times = [
            const TimeOfDay(hour: 8, minute: 0),
            const TimeOfDay(hour: 20, minute: 0),
          ];
          break;
        case ScheduleType.threeTimes:
          _times = [
            const TimeOfDay(hour: 8, minute: 0),
            const TimeOfDay(hour: 14, minute: 0),
            const TimeOfDay(hour: 20, minute: 0),
          ];
          break;
        case ScheduleType.fourTimes:
          _times = [
            const TimeOfDay(hour: 6, minute: 0),
            const TimeOfDay(hour: 12, minute: 0),
            const TimeOfDay(hour: 18, minute: 0),
            const TimeOfDay(hour: 23, minute: 0),
          ];
          break;
        case ScheduleType.intervalHours:
          _times = [_times.isNotEmpty ? _times.first : const TimeOfDay(hour: 8, minute: 0)];
          break;
        case ScheduleType.customCount:
        case ScheduleType.specificDays:
        case ScheduleType.customTimes:
          if (_times.isEmpty) {
            _times = [const TimeOfDay(hour: 8, minute: 0)];
          }
          break;
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 75);
    if (picked == null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final destPath = p.join(
      appDir.path,
      'med_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
    );
    await File(picked.path).copy(destPath);
    if (mounted) {
      setState(() => _imagePath = destPath);
    }
  }

  Future<void> _addOrEditTime({int? index}) async {
    final initial = index != null ? _times[index] : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      if (index != null) {
        _times[index] = picked;
      } else {
        _times.add(picked);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_times.isEmpty) {
      Get.snackbar('app_name'.tr, 'error_no_times'.tr);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final dosage = double.tryParse(_dosageCtrl.text.trim()) ?? 1.0;
      final stock = double.tryParse(_stockCtrl.text.trim()) ?? 0.0;
      final threshold = double.tryParse(_thresholdCtrl.text.trim()) ?? 5.0;
      final interval = int.tryParse(_intervalCtrl.text.trim());

      final medicine = MedicineModel(
        id: _editingId,
        name: _nameCtrl.text.trim(),
        genericName: _genericCtrl.text.trim().isEmpty
            ? null
            : _genericCtrl.text.trim(),
        imagePath: _imagePath,
        form: _selectedForm,
        dosage: dosage,
        dosageUnit: _dosageUnit,
        instructions: _instructionsCtrl.text.trim().isEmpty
            ? null
            : _instructionsCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        stockQuantity: stock,
        stockThreshold: threshold,
        isActive: _isActive,
      );

      final scheduleTimes = _times.map((t) {
        final hh = t.hour.toString().padLeft(2, '0');
        final mm = t.minute.toString().padLeft(2, '0');
        return ScheduleTimeModel(
          scheduleId: 0,
          time: '$hh:$mm',
          dosageAmount: dosage,
        );
      }).toList();

      final schedule = MedicineScheduleModel(
        medicineId: _editingId ?? 0,
        scheduleType: _scheduleType,
        intervalHours:
            _scheduleType == ScheduleType.intervalHours ? (interval ?? 8) : null,
        daysOfWeek: _daysOfWeek.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : _daysOfWeek,
        times: scheduleTimes,
      );

      await _controller.saveMedicine(medicine: medicine, schedule: schedule);
      Get.back();
      Get.snackbar('app_name'.tr, 'medicine_saved'.tr);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _genericCtrl.dispose();
    _dosageCtrl.dispose();
    _instructionsCtrl.dispose();
    _notesCtrl.dispose();
    _stockCtrl.dispose();
    _thresholdCtrl.dispose();
    _intervalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _editingId == null ? 'add_medicine'.tr : 'edit_medicine'.tr,
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // Section 1: Basic Info
            _SectionTitle('basic_info'.tr),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(labelText: 'trade_name'.tr),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'error_required'.tr
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _genericCtrl,
                    decoration: InputDecoration(labelText: 'generic_name'.tr),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'medicine_form'.tr,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: MedicineForm.values.map((f) {
                      final selected = f == _selectedForm;
                      return ChoiceChip(
                        avatar: Icon(
                          f.icon,
                          size: 16,
                          color: selected ? primary : null,
                        ),
                        label: Text(f.translationKey.tr),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedForm = f),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'medicine_image'.tr,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (_imagePath != null && File(_imagePath!).existsSync())
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_imagePath!),
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                      if (_imagePath != null) const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                        ),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: Text('pick_camera'.tr),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.gallery),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                        ),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: Text('pick_gallery'.tr),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 2: Dosage & Instructions
            _SectionTitle('dosage_info'.tr),
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _dosageCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(labelText: 'dosage'.tr),
                          validator: (v) {
                            final parsed = double.tryParse(v ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'error_invalid_number'.tr;
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: _unitKeys.any((k) => k.tr == _dosageUnit)
                              ? _dosageUnit
                              : _unitKeys.first.tr,
                          decoration:
                              InputDecoration(labelText: 'dosage_unit'.tr),
                          items: _unitKeys
                              .map((k) => DropdownMenuItem(
                                    value: k.tr,
                                    child: Text(k.tr),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _dosageUnit = val);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _instructionsCtrl,
                    decoration: InputDecoration(labelText: 'instructions'.tr),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: 'notes'.tr),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 3: Schedule & Times
            _SectionTitle('schedule_info'.tr),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<ScheduleType>(
                    initialValue: _scheduleType,
                    decoration: InputDecoration(labelText: 'schedule_type'.tr),
                    items: ScheduleType.values
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.translationKey.tr),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) _onScheduleTypeChanged(val);
                    },
                  ),
                  if (_scheduleType == ScheduleType.intervalHours) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _intervalCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          InputDecoration(labelText: 'interval_hours'.tr),
                    ),
                  ],
                  if (_scheduleType == ScheduleType.specificDays) ...[
                    const SizedBox(height: 12),
                    Text(
                      'select_days'.tr,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: List.generate(7, (i) {
                        final day = i + 1;
                        final selected = _daysOfWeek.contains(day);
                        return FilterChip(
                          label: Text('day_$day'.tr),
                          selected: selected,
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _daysOfWeek.add(day);
                              } else if (_daysOfWeek.length > 1) {
                                _daysOfWeek.remove(day);
                              }
                            });
                          },
                        );
                      }),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...List.generate(_times.length, (idx) {
                        final t = _times[idx];
                        final label =
                            '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                        return InputChip(
                          label: Text(label),
                          avatar: const Icon(Icons.access_time_rounded, size: 16),
                          onPressed: () => _addOrEditTime(index: idx),
                          onDeleted: _times.length > 1
                              ? () => setState(() => _times.removeAt(idx))
                              : null,
                        );
                      }),
                      if (_scheduleType != ScheduleType.intervalHours)
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 18),
                          label: Text('add_time'.tr),
                          onPressed: () => _addOrEditTime(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _startDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setState(() => _startDate = picked);
                            }
                          },
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44)),
                          child: Text(
                              '${'start_date'.tr}: ${DateTimeUtils.formatDate(_startDate)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate:
                                  _endDate ?? _startDate.add(const Duration(days: 7)),
                              firstDate: _startDate,
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setState(() => _endDate = picked);
                            }
                          },
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44)),
                          child: Text(
                            _endDate != null
                                ? '${'end_date'.tr}: ${DateTimeUtils.formatDate(_endDate!)}'
                                : 'open_ended'.tr,
                          ),
                        ),
                      ),
                      if (_endDate != null)
                        IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setState(() => _endDate = null),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 4: Stock
            _SectionTitle('stock_info'.tr),
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: 'stock_quantity'.tr),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _thresholdCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          InputDecoration(labelText: 'stock_threshold'.tr),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('save'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
