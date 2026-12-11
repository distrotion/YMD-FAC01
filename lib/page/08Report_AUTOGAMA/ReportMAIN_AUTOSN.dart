import 'dart:convert';
import 'dart:html';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../widget/common/ComBtnExportExcel.dart';
import '../../widget/common/ComReportToolbar.dart';
import '../../styles/plating_theme.dart';
import '../../config/app_config.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/BlocEvent/08-01-CsvExportEvent_AUTOGAMA.dart';
import '../../data/global.dart';
import '../../data/model.dart';
import '../../data/modelmaster.dart';
import '../../widget/table/exportTable.dart';
import '../../data/mes_repository.dart';
import '../../model/stage_table.dart';
import '../../widget/table/ComStageTable.dart';
import '../../widget/function/import_part_csv.dart';
import 'ReportVAR_AUTOSN.dart';

DateTime selectedDate = DateTime.now();
ScrollController _controllerReportH = ScrollController();

class CsvPicker_AUTOGAMA extends StatefulWidget {
  CsvPicker_AUTOGAMA({Key? key, this.datatable}) : super(key: key);
  List<YMDDATAMASTERmodel2>? datatable;

  @override
  State<CsvPicker_AUTOGAMA> createState() => _CsvPicker_AUTOGAMAState();
}

class _CsvPicker_AUTOGAMAState extends State<CsvPicker_AUTOGAMA> {
  /// Tank columns from the MES Line Recorder config: only the values each tank records.
  List<StageColumn> _stageColumns = const [];

  Future<void> _loadStageColumns() async {
    final columns = await MesRepository.fetchStageColumns(MesLines.autoGama);
    if (columns != null && mounted) setState(() => _stageColumns = columns);
  }

  Future<void> _importNames() async {
    final result = await pickAndImportPartCsv(MesLines.autoGama);
    if (result == null || !mounted) return;
    showImportResult(result);
    if (INDreportGAMAVAR.selectedDate != '') {
      context.read<CsvExport_AUTOGAMA_Bloc>().add(CsvExport_AUTOGAMAGetData_R());
    }
  }

  @override
  void initState() {
    super.initState();
    _loadStageColumns();
    context.read<CsvExport_AUTOGAMA_Bloc>().add(CsvExport_AUTOGAMAGetData_R());
  }

  @override
  Widget build(BuildContext context) {
    Pagememory = 8;
    List<YMDDATAMASTERmodel2> _datatable = widget.datatable ?? [];

    Future<void> _selectDate(BuildContext context) async {
      final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: selectedDate,
          firstDate: DateTime(2015, 8),
          lastDate: DateTime(2101));
      if (picked != null && picked != selectedDate)
        setState(() {
          selectedDate = picked;
          INDreportGAMAVAR.selectedDate = "${selectedDate.toLocal()}".split(' ')[0];
          // print(selectedDate);
        });
    }

    return SizedBox(
      height: 700,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ComReportToolbar(
            date: INDreportGAMAVAR.selectedDate,
            onPickDate: () => _selectDate(context),
            onShow: () =>
                context.read<CsvExport_AUTOGAMA_Bloc>().add(CsvExport_AUTOGAMAGetData_R()),
            onExportCsv: () =>
                context.read<CsvExport_AUTOGAMA_Bloc>().add(CsvExport_AUTOGAMAGetData()),
            excelButton: ComBtnExportExcel(
                spec: MesLines.autoGama, dateOf: () => INDreportGAMAVAR.selectedDate),
            onImport: _importNames,
          ),
          if (_datatable.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Text(
                'No jigs shown for ${INDreportGAMAVAR.selectedDate}. Pick another day or press Show day.',
                style: PlatingText.body,
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: Scrollbar(
              controller: _controllerReportH,
              thumbVisibility: true,
              interactive: true,
              thickness: 10,
              radius: const Radius.circular(20),
              child: SingleChildScrollView(
                controller: _controllerReportH,
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ComStageTableHeader(
                  columns: _stageColumns,
                  showPart: MesLines.autoGama.hasPlcPart,
                  showProgramNo: MesLines.autoGama.showProgramNo),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            for (int i = 0; i < _datatable.length; i++) ...[
                              //
                              ComStageTableRow(
                                columns: _stageColumns,
                                row: _datatable[i].raw,
                                showPart: MesLines.autoGama.hasPlcPart,
                                showProgramNo: MesLines.autoGama.showProgramNo,
                                index: i,
                                no: _datatable[i].NO,
                                barNo: _datatable[i].PartNO,
                                programNo: _datatable[i].PartName,
                                qty: _datatable[i].QTY,
                                loadingTime: _datatable[i].LoadingTime01,
                              ),
                            ]
                          ],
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
    );
  }
}
