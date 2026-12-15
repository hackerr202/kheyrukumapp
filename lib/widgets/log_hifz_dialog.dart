import 'package:flutter/material.dart';
import '../core/localization/app_localizations.dart';
import '../core/models/student.dart';
import '../core/services/auth_session_service.dart';
import '../core/services/student_service.dart';
import '../core/services/supabase_service.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/surah_names.dart';

/// Reusable dialog for Teachers & Admins to log a structured daily Hifz
/// recitation entry (`public.hifz_records`) and keep the student's milestone synced.
class LogHifzDialog extends StatefulWidget {
  final Student student;
  final ScaffoldMessengerState? hostMessenger;

  const LogHifzDialog({
    super.key,
    required this.student,
    this.hostMessenger,
  });

  static Future<bool?> show(
    BuildContext context, {
    required Student student,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => LogHifzDialog(
        student: student,
        hostMessenger: ScaffoldMessenger.of(context),
      ),
    );
  }

  @override
  State<LogHifzDialog> createState() => _LogHifzDialogState();
}

class _LogHifzDialogState extends State<LogHifzDialog> {
  late int _selectedJuz;
  late int _selectedSurah;
  String _sessionType = 'sabaq';
  String _rating = 'good';
  DateTime _sessionDate = DateTime.now();

  late final TextEditingController _fromAyahCtrl;
  late final TextEditingController _toAyahCtrl;
  final _mistakesCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedJuz = widget.student.currentJuz.clamp(1, 30);
    _selectedSurah = SurahNames.validatedSurahForJuz(
      _selectedJuz,
      widget.student.currentSurah,
    );
    final startAyah =
        widget.student.currentAyah > 0 ? widget.student.currentAyah : 1;
    _fromAyahCtrl = TextEditingController(text: '$startAyah');
    _toAyahCtrl = TextEditingController(text: '${startAyah + 4}');
  }

  @override
  void dispose() {
    _fromAyahCtrl.dispose();
    _toAyahCtrl.dispose();
    _mistakesCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<int> _surahsForSelectedJuz() {
    final (start, end) = SurahNames.surahRangeForJuz(_selectedJuz);
    return List<int>.generate(end - start + 1, (i) => start + i);
  }

  Future<void> _submit() async {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final messenger = widget.hostMessenger ?? ScaffoldMessenger.of(context);

    final fromAyah =
        (int.tryParse(_fromAyahCtrl.text.trim()) ?? 1).clamp(1, 286);
    final parsedTo =
        (int.tryParse(_toAyahCtrl.text.trim()) ?? fromAyah).clamp(1, 286);
    final toAyah = parsedTo < fromAyah ? fromAyah : parsedTo;
    final mistakes = int.tryParse(_mistakesCtrl.text.trim()) ?? 0;

    setState(() => _isSaving = true);
    try {
      await StudentService.instance.recordHifzLog(
        studentId: widget.student.id,
        juzNumber: _selectedJuz,
        surahNumber: _selectedSurah,
        ayahStart: fromAyah,
        ayahEnd: toAyah,
        sessionType: _sessionType,
        rating: _rating,
        mistakesCount: mistakes < 0 ? 0 : mistakes,
        tajweedNotes: _notesCtrl.text.trim(),
        sessionDate: _sessionDate,
        teacherName: AuthSessionService.instance.userName,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            loc.tr('hifzLoggedSuccessMsg', {
              'name': widget.student.fullName,
            }),
          ),
          backgroundColor: p.success,
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            loc.tr('failedLogHifzMsg', {
              'error': SupabaseService.cleanErrorMessage(e),
            }),
          ),
          backgroundColor: p.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final surahs = _surahsForSelectedJuz();
    final safeSurah =
        surahs.contains(_selectedSurah) ? _selectedSurah : surahs.first;

    return AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Icon(Icons.menu_book_rounded, color: p.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              loc.tr('logHifzDialogTitle', {'name': widget.student.fullName}),
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc.translate('hifzSessionTypeLabel'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text(loc.translate('hifzTypeSabaq')),
                    selected: _sessionType == 'sabaq',
                    onSelected: _isSaving
                        ? null
                        : (v) {
                            if (v) setState(() => _sessionType = 'sabaq');
                          },
                  ),
                  ChoiceChip(
                    label: Text(loc.translate('hifzTypeSabqi')),
                    selected: _sessionType == 'sabqi',
                    onSelected: _isSaving
                        ? null
                        : (v) {
                            if (v) setState(() => _sessionType = 'sabqi');
                          },
                  ),
                  ChoiceChip(
                    label: Text(loc.translate('hifzTypeManzil')),
                    selected: _sessionType == 'manzil',
                    onSelected: _isSaving
                        ? null
                        : (v) {
                            if (v) setState(() => _sessionType = 'manzil');
                          },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      value: _selectedJuz,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: loc.juzLabel),
                      items: List.generate(30, (i) {
                        final j = i + 1;
                        return DropdownMenuItem(
                          value: j,
                          child: Text(
                            loc.tr('juzNumber', {'juz': '$j'}),
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }),
                      onChanged: _isSaving
                          ? null
                          : (val) {
                              if (val == null) return;
                              setState(() {
                                _selectedJuz = val;
                                _selectedSurah =
                                    SurahNames.validatedSurahForJuz(
                                  val,
                                  _selectedSurah,
                                );
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<int>(
                      value: safeSurah,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: loc.surahLabel),
                      items: surahs.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(
                            '$s. ${SurahNames.nameFor(s, languageCode: loc.locale.languageCode)}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: _isSaving
                          ? null
                          : (val) {
                              if (val != null) {
                                setState(() => _selectedSurah = val);
                              }
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _fromAyahCtrl,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: loc.translate('fromAyahLabel'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _toAyahCtrl,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: loc.translate('toAyahLabel'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      value: _rating,
                      isExpanded: true,
                      decoration:
                          InputDecoration(labelText: loc.tajweedEvaluation),
                      items: [
                        DropdownMenuItem(
                          value: 'excellent',
                          child: Text(loc.ratingExcellent),
                        ),
                        DropdownMenuItem(
                          value: 'very_good',
                          child: Text(loc.ratingVeryGood),
                        ),
                        DropdownMenuItem(
                          value: 'good',
                          child: Text(loc.ratingGood),
                        ),
                        DropdownMenuItem(
                          value: 'needs_revision',
                          child: Text(loc.ratingNeedsRevision),
                        ),
                      ],
                      onChanged: _isSaving
                          ? null
                          : (val) {
                              if (val != null) setState(() => _rating = val);
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _mistakesCtrl,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: loc.translate('mistakesCountLabel'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _isSaving
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _sessionDate,
                          firstDate: DateTime(2020),
                          lastDate:
                              DateTime.now().add(const Duration(days: 7)),
                        );
                        if (picked != null && mounted) {
                          setState(() => _sessionDate = picked);
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_rounded,
                          size: 16, color: p.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          loc.tr('dateLineLabel', {
                            'date':
                                _sessionDate.toIso8601String().substring(0, 10),
                          }),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                      ),
                      Text(
                        loc.changeAction,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                enabled: !_isSaving,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: loc.translate('tajweedNotesOptionalLabel'),
                  hintText: loc.translate('tajweedNotesHint'),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(loc.save),
        ),
      ],
    );
  }
}
