import 'dart:io';
import 'package:image/image.dart';

void main() {
  final file = File('assets/icon.png');
  if (!file.existsSync()) {
    print('File not found');
    return;
  }
  
  final image = decodeImage(file.readAsBytesSync());
  if (image == null) {
    print('Could not decode');
    return;
  }
  
  // 30% larger canvas means the logo inside it will be ~23% smaller.
  final int newWidth = (image.width * 0.88).round();
  final int newHeight = (image.height * 0.88).round();
  final int size = newWidth > newHeight ? newWidth : newHeight;
  
  final newImage = Image(width: size, height: size);
  
  final bgPixel = image.getPixel(0, 0);
  
  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      newImage.setPixel(x, y, bgPixel);
    }
  }
  
  final offsetX = ((size - image.width) / 2).round();
  final offsetY = ((size - image.height) / 2).round() - (size * 0.02).round();
  
  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      final p = image.getPixel(x, y);
      final tx = offsetX + x;
      final ty = offsetY + y;
      if (tx >= 0 && tx < size && ty >= 0 && ty < size) {
        newImage.setPixel(tx, ty, p);
      }
    }
  }
  
  final out = File('assets/padded_icon.png');
  out.writeAsBytesSync(encodePng(newImage));
  print('Created padded_icon.png');
  final r = bgPixel.r.toInt().toRadixString(16).padLeft(2, '0');
  final g = bgPixel.g.toInt().toRadixString(16).padLeft(2, '0');
  final b = bgPixel.b.toInt().toRadixString(16).padLeft(2, '0');
  print('New BGColor: #' + r + g + b);
}
