import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import '../../styles/plating_theme.dart';

/// Popup that changes one hand-typed value of a bar (program no., QTY) in MES.
/// Returns true when MES saved it, false when the user closed it or MES refused.
Future<bool> showEditJobValue(
  BuildContext context, {
  required MesLineSpec spec,
  required String itemId,
  required String barNo,
  required String field,
  required String fieldLabel,
  String current = '',
  bool numbersOnly = false,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x99091526),
    builder: (_) => _EditJobValueDialog(
      spec: spec,
      itemId: itemId,
      barNo: barNo,
      field: field,
      fieldLabel: fieldLabel,
      current: current,
      numbersOnly: numbersOnly,
    ),
  );
  return saved ?? false;
}

class _EditJobValueDialog extends StatefulWidget {
  const _EditJobValueDialog({
    required this.spec,
    required this.itemId,
    required this.barNo,
    required this.field,
    required this.fieldLabel,
    required this.current,
    required this.numbersOnly,
  });
  final MesLineSpec spec;
  final String itemId;
  final String barNo;
  final String field;
  final String fieldLabel;
  final String current;
  final bool numbersOnly;

  @override
  State<_EditJobValueDialog> createState() => _EditJobValueDialogState();
}

class _EditJobValueDialogState extends State<_EditJobValueDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.current == '-' ? '' : widget.current);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = await MesRepository.setJobValue(
        widget.spec, widget.itemId, widget.field, _controller.text.trim());
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = 'MES did not save it. Check that KPE MES is running, then press Save again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: PlatingColors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: SizedBox(
        width: 400,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 14, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: PlatingColors.robot.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_rounded, color: Color(0xFF8A6A00), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.fieldLabel,
                            style: PlatingText.pageTitle.copyWith(fontSize: 19)),
                        Text('Bar ${widget.barNo}', style: PlatingText.body),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded, color: PlatingColors.ink),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  enabled: !_saving,
                  keyboardType: widget.numbersOnly ? TextInputType.number : TextInputType.text,
                  inputFormatters: [
                    if (widget.numbersOnly) FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(60),
                  ],
                  onSubmitted: (_) => _save(),
                  style: PlatingText.value.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    labelText: widget.fieldLabel,
                    helperText: 'Leave it empty to clear the value.',
                    filled: true,
                    fillColor: PlatingColors.floor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: PlatingColors.ink, width: 1.6),
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: PlatingText.body.copyWith(color: PlatingColors.alarm)),
              ],
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(foregroundColor: PlatingColors.inkSoft),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(_saving ? 'Saving' : 'Save'),
                      style: FilledButton.styleFrom(
                        backgroundColor: PlatingColors.ink,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
