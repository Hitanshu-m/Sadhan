import 'dart:io';
import 'package:image/image.dart';

void main() {
  final file = File('assets/icons.png');
  if (!file.existsSync()) {
    print('File not found');
    return;
  }
  final image = decodeImage(file.readAsBytesSync());
  if (image == null) {
    print('Could not decode');
    return;
  }
  final pixel = image.getPixel(0, 0);
  final r = pixel.r.toInt().toRadixString(16).padLeft(2, '0');
  final g = pixel.g.toInt().toRadixString(16).padLeft(2, '0');
  final b = pixel.b.toInt().toRadixString(16).padLeft(2, '0');
  print('#' + r + g + b);
}
