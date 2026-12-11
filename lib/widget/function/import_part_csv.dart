import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/Cubit/NotificationEvent.dart';
import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import 'decode_csv_bytes.dart';

/// Lets the user pick a CSV and saves its Program no. and QTY to MES.
/// Returns null when the user closed the file dialog without picking a file.
Future<CsvUploadResult?> pickAndImportPartCsv(MesLineSpec spec) async {
  final picked = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['csv'],
    withData: true,
  );
  final bytes = picked?.files.first.bytes;
  if (bytes == null) return null;
  try {
    return await MesRepository.uploadPartCsv(spec, decodeCsvBytes(bytes));
  } catch (error) {
    return CsvUploadResult(updated: 0, failed: 0, message: 'Cannot read this CSV file: $error');
  }
}

void showImportResult(CsvUploadResult result) {
  final bool allSaved = result.failed == 0 && result.message.isEmpty;
  final String text = result.message.isNotEmpty
      ? result.message
      : result.failed == 0
          ? 'Import: ${result.updated} bars saved'
          : 'Import: ${result.updated} bars saved, ${result.failed} not saved. '
              'Check the Item column was not changed, and that KPE MES is running.';
  BlocProvider.of<BlocNotification>(contextGB).UpdateNotification(
      '', text, allSaved ? enumNotificationlist.Success : enumNotificationlist.Error);
}
