import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'api.dart';

Future<String?> takeDriverPhoto(String prefix) async {
  final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70, maxWidth: 1600);
  if (picked == null) return null;
  if (await picked.length() > 2000000) throw const ApiFailure('Photo must be under 2 MB', 0);
  final dir = await getApplicationDocumentsDirectory();
  final file = await File(picked.path).copy('${dir.path}/$prefix-${DateTime.now().microsecondsSinceEpoch}.jpg');
  return file.path;
}
