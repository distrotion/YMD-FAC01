import 'dart:async';

import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/BlocEvent/01-01-getactualdata.dart';
import '../../bloc/BlocEvent/07-01-getactualdata_AUTOGAMA.dart';
import '../../widget/common/ComEditJobValue.dart';
import '../../config/app_config.dart';
import '../../bloc/Cubit/NotificationEvent.dart';
import '../../data/global.dart';

import '../../data/modelmaster.dart';
import '../../widget/common/ComInputText.dart';
import '../../data/mes_repository.dart';
import '../../model/stage_table.dart';
import '../../widget/table/ComStageTable.dart';
import 'Dashboardvar_AUTOSN.dart';

late BuildContext dhcontext_AUTOGAMA;

ScrollController _controllerReportH = ScrollController();
ScrollController _controllerReportV = ScrollController();

class DashBoard_AUTOGAMA extends StatelessWidget {
  DashBoard_AUTOGAMA({Key? key, this.datatable}) : super(key: key);
  List<YMDDATAMASTERmodel2>? datatable;

  @override
  Widget build(BuildContext context) {
    dhcontext_AUTOGAMA = context;
    return DashBoard_AUTOGAMABody(
      datatable: datatable,
    );
  }
}

class DashBoard_AUTOGAMABody extends StatefulWidget {
  DashBoard_AUTOGAMABody({Key? key, this.datatable}) : super(key: key);
  List<YMDDATAMASTERmodel2>? datatable;

  @override
  State<DashBoard_AUTOGAMABody> createState() => _DashBoard_AUTOGAMABodyState();
}

int ing = 0;

// Timer timer = new Timer(new Duration(seconds: 3), () {
//   debugPrint("Print after 3 seconds");
//     ing++;
//     print(ing);
// });

class _DashBoard_AUTOGAMABodyState extends State<DashBoard_AUTOGAMABody> {
  /// Tank columns from the MES Line Recorder config: only the values each tank records.
  List<StageColumn> _stageColumns = const [];

  Future<void> _loadStageColumns() async {
    final columns = await MesRepository.fetchStageColumns(MesLines.autoGama);
    if (columns != null && mounted) setState(() => _stageColumns = columns);
  }

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadStageColumns();
    context.read<ACTUALDATA_AUTOGAMA_Bloc>().add(ACTUALDATA_AUTOGAMA_Pressed());
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      context.read<ACTUALDATA_AUTOGAMA_Bloc>().add(ACTUALDATA_AUTOGAMA_Pressed());
    });

    //----------
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // dhcontext_AUTOGAMA = context;
    Pagememory = 7;
    List<YMDDATAMASTERmodel2> _datatable = widget.datatable ?? [];

    return SizedBox(
      height: 700,
      // width: 800,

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
            children: [
              Container(
                child: Text(""),
              ),
              ComStageTableHeader(
                  columns: _stageColumns,
                  showPart: MesLines.autoGama.hasPlcPart,
                  showProgramNo: MesLines.autoGama.showProgramNo),
              Expanded(
                child: SingleChildScrollView(
                  controller: _controllerReportV,
                  // scrollDirection: Axis.horizontal,
                  child: Column(children: [
                    for (int i = 0; i < _datatable.length; i++) ...[
                      // for (int i = 0; i < 10; i++) ...[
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
                        onEditProgramNo: () => _editValue(_datatable[i].Item, _datatable[i].PartNO,
                            'PartName', 'Program no.', _datatable[i].PartName, false),
                        onEditQty: () => _editValue(_datatable[i].Item, _datatable[i].PartNO, 'QTY',
                            'QTY', _datatable[i].QTY, true),
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the edit popup for one value of one bar, then reads the table again.
  Future<void> _editValue(String itemId, String? barNo, String field, String label,
      String? current, bool numbersOnly) async {
    final saved = await showEditJobValue(
      context,
      spec: MesLines.autoGama,
      itemId: itemId,
      barNo: barNo ?? itemId,
      field: field,
      fieldLabel: label,
      current: current ?? '',
      numbersOnly: numbersOnly,
    );
    if (!saved || !mounted) return;
    BlocProvider.of<BlocNotification>(contextGB)
        .UpdateNotification('', '$label saved for bar ${barNo ?? itemId}', enumNotificationlist.Success);
    context.read<ACTUALDATA_AUTOGAMA_Bloc>().add(ACTUALDATA_AUTOGAMA_Pressed());
  }
}
