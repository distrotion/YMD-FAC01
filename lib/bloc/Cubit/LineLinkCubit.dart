import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import '../../model/line_link.dart';

/// PLC / MES status of every line (key: MES line id), read again every [readEvery]. Provided
/// once at the app root so the home page, the menu and every line monitor share one reading.
class LineLinkCubit extends Cubit<Map<String, LineLink>> {
  LineLinkCubit({this.lines = MesLines.all})
      : super({for (final spec in lines) spec.line: LineLink.checking}) {
    _read();
    _timer = Timer.periodic(readEvery, (_) => _read());
  }

  static const Duration readEvery = Duration(seconds: 10);

  final List<MesLineSpec> lines;
  Timer? _timer;
  bool _reading = false;

  Future<void> _read() async {
    // A slow MES must not pile up reads.
    if (_reading) return;
    _reading = true;
    try {
      final links = await Future.wait(lines.map(MesRepository.fetchLineLink));
      if (isClosed) return;
      emit({for (var i = 0; i < lines.length; i++) lines[i].line: links[i]});
    } finally {
      _reading = false;
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
