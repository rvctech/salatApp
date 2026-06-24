import 'dart:io';
import 'package:image/image.dart' as img;
void main() {
  final f = img.decodeImage(File('../assets/icon_downloaded.png').readAsBytesSync());
  if (f == null) { print('Failed to decode'); return; }
  print('${f.width}x${f.height}');
}
