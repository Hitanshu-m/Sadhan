import 'dart:io';
import 'package:image/image.dart';

void main() {
  final image = Image(width: 1, height: 1);
  final file = File('assets/transparent.png');
  file.writeAsBytesSync(encodePng(image));
  print('Transparent image created.');
}
