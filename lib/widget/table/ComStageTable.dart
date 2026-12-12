import 'package:flutter/material.dart';

import '../../data/mes_repository.dart';
import '../../model/stage_table.dart';
import '../../styles/plating_theme.dart';
import 'tablebox.dart';

/// Widths of the shared plating table, used by the header and every row so they line up.
class StageTableSize {
  static const double number = 40;
  static const double fixed = 120;
  static const double partNo = 80;
  static const double value = 56;

  /// A tank with only a time still needs room for its name.
  static const double minStage = 112;

  static double stageWidth(StageColumn column) {
    final width = column.values.length * value;
    return width < minStage ? minStage : width;
  }
}

/// Two-line header: the fixed bar columns, then one block per tank with only the values
/// MES records in that tank.
class ComStageTableHeader extends StatelessWidget {
  const ComStageTableHeader(
      {super.key,
      required this.columns,
      this.showPart = false,
      this.showProgramNo = true});
  final List<StageColumn> columns;

  /// Part No / Part Name read from the PLC per bar (only lines that have the lookup).
  final bool showPart;

  /// The hand-typed Program no. column (AUTO SN uses the PLC Part No instead).
  final bool showProgramNo;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PlatingColors.ink,
      child: Row(
        children: [
          _fixedHead('NO', StageTableSize.number),
          _fixedHead('Bar no.', StageTableSize.fixed),
          if (showPart) ...[
            _fixedHead('Part No', StageTableSize.partNo),
            _fixedHead('Part Name', StageTableSize.fixed),
          ],
          if (showProgramNo) _fixedHead('Program no.', StageTableSize.fixed),
          _fixedHead('QTY', StageTableSize.fixed),
          _fixedHead('01 Loading time', StageTableSize.fixed),
          for (final column in columns)
            SizedBox(
              width: StageTableSize.stageWidth(column),
              child: Column(
                children: [
                  oneunitbox(textColor: Colors.white, textin: column.title),
                  Row(
                    children: [
                      for (final value in column.values)
                        Expanded(
                            child: oneunitbox(
                                textColor: Colors.white, textin: value.label)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _fixedHead(String text, double width) =>
      SizedBox(width: width, child: rowbox_type0(Head: text));
}

/// One bar of the shared plating table. [row] is the MES row the bloc kept in the model.
class ComStageTableRow extends StatelessWidget {
  const ComStageTableRow({
    super.key,
    required this.columns,
    required this.row,
    required this.index,
    this.no,
    this.barNo,
    this.programNo,
    this.qty,
    this.loadingTime,
    this.onEditProgramNo,
    this.onEditQty,
    this.showPart = false,
    this.showProgramNo = true,
    this.oddReason,
    this.incomplete = false,
  });

  final List<StageColumn> columns;
  final Map<String, dynamic> row;

  /// Why this bar is probably empty; the row is tinted and the reason shows on hover.
  final String? oddReason;

  /// MES lost part of this bar's run: grey row, explained on hover.
  final bool incomplete;
  final int index;
  final String? no;
  final String? barNo;
  final String? programNo;
  final String? qty;
  final String? loadingTime;

  /// Null on pages where the values cannot be changed.
  final VoidCallback? onEditProgramNo;
  final VoidCallback? onEditQty;

  /// Shows the PLC Part No / Part Name the MES lookup saved on the bar.
  final bool showPart;

  /// The hand-typed Program no. column (AUTO SN uses the PLC Part No instead).
  final bool showProgramNo;

  @override
  Widget build(BuildContext context) {
    final odd = oddReason != null;
    final marked = odd || incomplete;
    final line = Container(
      color: odd
          ? PlatingColors.suspectRow
          : incomplete
              ? PlatingColors.incompleteRow
              : (index % 2 == 0 ? Colors.white : PlatingColors.rowAlt),
      child: Row(
        children: [
          SizedBox(
              width: StageTableSize.number,
              child: marked
                  ? Row(children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 2),
                        child: odd
                            ? const Icon(Icons.help_outline_rounded,
                                size: 13, color: PlatingColors.suspectInk)
                            : const Icon(Icons.link_off_rounded,
                                size: 13, color: PlatingColors.incompleteInk),
                      ),
                      Expanded(child: oneunitbox(textin: no ?? '')),
                    ])
                  : oneunitbox(textin: no ?? '')),
          SizedBox(
              width: StageTableSize.fixed,
              child: oneunitbox(textin: barNo ?? '')),
          if (showPart) ...[
            SizedBox(
                width: StageTableSize.partNo,
                child: oneunitbox(textin: MesRepository.plcPartNo(row) ?? '-')),
            SizedBox(
                width: StageTableSize.fixed,
                child:
                    oneunitbox(textin: MesRepository.plcPartName(row) ?? '-')),
          ],
          if (showProgramNo)
            SizedBox(
              width: StageTableSize.fixed,
              child: rowbox_type0_edit(
                Head: programNo,
                hint: 'Click to change the program no.',
                onTap: onEditProgramNo,
              ),
            ),
          SizedBox(
            width: StageTableSize.fixed,
            child: rowbox_type0_edit(
                Head: qty, hint: 'Click to change the QTY', onTap: onEditQty),
          ),
          SizedBox(
              width: StageTableSize.fixed,
              child: oneunitbox(textin: loadingTime ?? '')),
          for (final column in columns)
            SizedBox(
              width: StageTableSize.stageWidth(column),
              child: Row(
                children: [
                  for (final value in column.values)
                    Expanded(
                      child: oneunitbox(
                          textin: MesRepository.stageText(
                              row, column.station, value)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    if (odd) return Tooltip(message: 'Probably an empty bar\n$oddReason', child: line);
    if (incomplete) {
      return Tooltip(
          message: 'Incomplete record: part of this bar\'s run was not recorded, '
              'so missing tanks do not mean anything',
          child: line);
    }
    return line;
  }
}

/// One line above a line's table explaining the row tints; the empty-bar part only on lines
/// that check for empty bars.
class OddBarLegend extends StatelessWidget {
  const OddBarLegend({Key? key, this.showEmptyBar = true}) : super(key: key);

  final bool showEmptyBar;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (showEmptyBar) ...[
        _swatch(PlatingColors.suspectRow, PlatingColors.suspectInk),
        Text('Probably an empty bar',
            style: PlatingText.body.copyWith(color: PlatingColors.suspectInk)),
        const SizedBox(width: 16),
      ],
      _swatch(PlatingColors.incompleteRow, PlatingColors.incompleteInk),
      Text('Incomplete record  (point at a row for why)',
          style: PlatingText.body.copyWith(color: PlatingColors.incompleteInk)),
    ]);
  }

  Widget _swatch(Color fill, Color border) => Container(
        width: 14,
        height: 14,
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(color: fill, border: Border.all(color: border)),
      );
}
