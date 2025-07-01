import 'package:flutter/foundation.dart';

void dPrint(Object? obj, {bool printWrapped = false}) {
  if (!kDebugMode) return;

  if (printWrapped) {
    final message = obj.toString();
    final lines = _wrapText(message, 900); // fixed wrap width
    for (final line in lines) {
      // ignore: avoid_print
      print(line);
    }
  } else {
    // ignore: avoid_print
    print(obj);
  }
}

List<String> _wrapText(String text, int width) {
  final words = text.split(' ');
  final lines = <String>[];
  var currentLine = '';

  for (final word in words) {
    if ((currentLine + word).length >= width) {
      lines.add(currentLine.trimRight());
      currentLine = '';
    }
    currentLine += '$word ';
  }

  if (currentLine.isNotEmpty) {
    lines.add(currentLine.trimRight());
  }

  return lines;
}
