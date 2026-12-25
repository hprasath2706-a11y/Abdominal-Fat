import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_locale.dart';
import '../../core/theme.dart';
import '../../data/screening_model.dart';
import '../../data/supabase_service.dart';
import 'pose_guide_screen.dart';
import 'tape_mode_screen.dart';

class DetailsScreen extends StatefulWidget {
  final ScreeningDraft draft;
  final String userRole;
  final bool forceMinor;

  const DetailsScreen({
    super.key,
    required this.draft,
    required this.userRole,
    required this.forceMinor,
  });

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();

  String _gender = 'male';
  String _category = 'student';
  String? _ageWarning;

  @override
  void initState() {
    super.initState();
    if (widget.userRole != 'team') {
      final user = SupabaseService.currentUser;
      final meta = user?.userMetadata ?? {};
      final fn = (meta['first_name'] as String?)?.trim() ?? '';
      final ln = (meta['last_name'] as String?)?.trim() ?? '';
      final fullName = '$fn $ln'.trim();
      if (fullName.isNotEmpty) _nameCtrl.text = fullName;
      if (meta['age'] != null) _ageCtrl.text = '${meta['age']}';
      if (meta['gender'] is String) _gender = meta['gender'] as String;
      if (meta['category'] is String) _category = meta['category'] as String;
      if (meta['height_cm'] != null) _heightCtrl.text = '${meta['height_cm']}';
      if (meta['weight_kg'] != null) _weightCtrl.text = '${meta['weight_kg']}';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  bool _saveForm() {
    if (!_formKey.currentState!.validate()) return false;
    final age = int.parse(_ageCtrl.text.trim());
    if (age < 18 && !widget.draft.parentConsent) {
      setState(() => _ageWarning =
          'Parent/guardian consent from Step 1 is required for age under 18.');
      return false;
    }
    widget.draft.subjectName = _nameCtrl.text.trim();
    widget.draft.age = age;
    widget.draft.gender = _gender;
    widget.draft.category = _category;
    widget.draft.heightCm = double.tryParse(_heightCtrl.text.trim());
    widget.draft.weightKg = double.tryParse(_weightCtrl.text.trim());

    if (widget.userRole != 'team') {
      final parts = widget.draft.subjectName.split(RegExp(r'\s+'));
      final fn = parts.isNotEmpty ? parts.first : '';
      final ln = parts.length > 1 ? parts.sublist(1).join(' ') : '';
      SupabaseService.saveProfileDetails(
        firstName: fn,
        lastName: ln,
        age: age,
        gender: _gender,
        category: _category,
        heightCm: widget.draft.heightCm,
        weightKg: widget.draft.weightKg,
      ).catchError((_) {});
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.current();
    return Scaffold(
      appBar: AppBar(title: Text(s.detailsTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.step2Of5,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ClinicColors.primary)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: 0.4,
                  backgroundColor: ClinicColors.primary.withValues(alpha: 0.15),
                  color: ClinicColors.primary,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: s.fullName,
                          prefixIcon: const Icon(Icons.person_outline),
                        ),
                        validator: (v) => (v == null || v.trim().length < 2)
                            ? (s.ta ? 'முழுப் பெயரை உள்ளிடவும்' : 'Enter full name')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _ageCtrl,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(3),
                              ],
                              decoration: InputDecoration(
                                labelText: s.ageLabel,
                                suffixText: s.ta ? 'வயது' : 'yrs',
                              ),
                              validator: (v) {
                                final n = int.tryParse(v ?? '');
                                if (n == null || n < 5 || n > 120) {
                                  return '5–120';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<String>(
                              value: _gender,
                              isExpanded: true,
                              decoration:
                                  InputDecoration(labelText: s.genderLabel),
                              items: [
                                DropdownMenuItem(
                                    value: 'male', child: Text(s.male)),
                                DropdownMenuItem(
                                    value: 'female', child: Text(s.female)),
                                DropdownMenuItem(
                                    value: 'other', child: Text(s.other)),
                                DropdownMenuItem(
                                    value: 'prefer_not_to_say',
                                    child: Text(
                                        s.ta
                                            ? 'சொல்ல விரும்பவில்லை'
                                            : 'Prefer not to say',
                                        overflow: TextOverflow.ellipsis)),
                              ],
                              onChanged: (v) =>
                                  setState(() => _gender = v ?? 'male'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(s.categoryLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final item in [
                            ('student', s.student),
                            ('staff', s.staff),
                            ('visitor', s.visitor),
                          ])
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: ChoiceChip(
                                  label: SizedBox(
                                    width: double.infinity,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        item.$2,
                                        maxLines: 1,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: _category == item.$1
                                              ? Colors.white
                                              : ClinicColors.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                  selected: _category == item.$1,
                                  selectedColor: ClinicColors.primary,
                                  backgroundColor: ClinicColors.secondaryBg,
                                  showCheckmark: false,
                                  onSelected: (_) =>
                                      setState(() => _category = item.$1),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _heightCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d{0,3}(\.\d{0,1})?')),
                              ],
                              decoration: InputDecoration(
                                labelText: s.heightCm,
                                hintText: s.ta ? 'விருப்பம்' : 'Optional',
                                suffixText: 'cm',
                                prefixIcon: const Icon(Icons.height),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return null;
                                final n = double.tryParse(v.trim());
                                if (n == null || n < 50 || n > 260) {
                                  return '50–260 cm';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _weightCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              textInputAction: TextInputAction.done,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d{0,3}(\.\d{0,1})?')),
                              ],
                              decoration: InputDecoration(
                                labelText: s.weightKg,
                                hintText: s.ta ? 'விருப்பம்' : 'Optional',
                                suffixText: 'kg',
                                prefixIcon:
                                    const Icon(Icons.monitor_weight_outlined),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return null;
                                final n = double.tryParse(v.trim());
                                if (n == null || n < 10 || n > 350) {
                                  return '10–350 kg';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_ageWarning != null) ...[
                        const SizedBox(height: 10),
                        Text(_ageWarning!,
                            style:
                                const TextStyle(color: ClinicColors.highRisk)),
                      ],
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (!_saveForm()) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PoseGuideScreen(
                            draft: widget.draft, userRole: widget.userRole),
                      ),
                    );
                  },
                  child: Text(s.continuePoseGuide),
                ),
                TextButton(
                  onPressed: () {
                    if (!_saveForm()) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TapeModeScreen(
                            draft: widget.draft, userRole: widget.userRole),
                      ),
                    );
                  },
                  child: Text(s.useTapeInstead),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
