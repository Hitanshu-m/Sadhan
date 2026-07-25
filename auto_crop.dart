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
  
  final bgPixel = image.getPixel(0, 0);
  final bgColor = bgPixel;
  
  int minX = image.width;
  int minY = image.height;
  int maxX = 0;
  int maxY = 0;
  
  bool isDifferent(Pixel p, Pixel bg) {
    if (p.a == 0 && bg.a == 0) return false;
    final dr = (p.r - bg.r).abs();
    final dg = (p.g - bg.g).abs();
    final db = (p.b - bg.b).abs();
    final da = (p.a - bg.a).abs();
    return (dr > 10 || dg > 10 || db > 10 || da > 10);
  }

  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      if (isDifferent(image.getPixel(x, y), bgColor)) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  
  if (minX > maxX || minY > maxY) {
    print('Image is completely blank or uniform color.');
    return;
  }
  
  final contentWidth = maxX - minX + 1;
  final contentHeight = maxY - minY + 1;
  
  final size = contentWidth > contentHeight ? contentWidth : contentHeight;
  final paddedSize = (size * 1.5).round();
  
  final newImage = Image(width: paddedSize, height: paddedSize);
  
  for (int y = 0; y < paddedSize; y++) {
    for (int x = 0; x < paddedSize; x++) {
      newImage.setPixel(x, y, bgColor);
    }
  }
  
  final offsetX = ((paddedSize - contentWidth) / 2).round();
  final offsetY = ((paddedSize - contentHeight) / 2).round();
  
  for (int y = 0; y < contentHeight; y++) {
    for (int x = 0; x < contentWidth; x++) {
      final p = image.getPixel(minX + x, minY + y);
      if (p.a > 0) {
        newImage.setPixel(offsetX + x, offsetY + y, p);
      }
    }
  }
  
  final out = File('assets/perfect_icon.png');
  out.writeAsBytesSync(encodePng(newImage));
  print('Created perfect_icon.png');
  
  final r = bgPixel.r.toInt().toRadixString(16).padLeft(2, '0');
  final g = bgPixel.g.toInt().toRadixString(16).padLeft(2, '0');
  final b = bgPixel.b.toInt().toRadixString(16).padLeft(2, '0');
  print('BGColor: #' + r + g + b);
}
