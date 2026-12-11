import 'dart:convert';
import 'dart:typed_data';

/// Text of a CSV file saved by this app or by Excel: UTF-8 with or without a BOM, or the
/// Thai Windows code page (Windows-874) that Excel uses for "CSV (Comma delimited)".
String decodeCsvBytes(Uint8List bytes) {
  var data = bytes;
  if (data.length >= 3 && data[0] == 0xEF && data[1] == 0xBB && data[2] == 0xBF) {
    data = data.sublist(3);
  }
  try {
    return utf8.decode(data);
  } on FormatException {
    return String.fromCharCodes(data.map(_windows874ToUnicode));
  }
}

int _windows874ToUnicode(int byte) {
  if (byte >= 0xA1 && byte <= 0xFB) return byte + 0x0D60;
  if (byte == 0xA0) return 0x00A0;
  return byte;
}
