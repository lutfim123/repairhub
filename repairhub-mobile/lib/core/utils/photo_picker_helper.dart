import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

class PickedPhotoData {
  const PickedPhotoData({
    required this.bytes,
    required this.filename,
  });

  final Uint8List bytes;
  final String filename;
}

abstract final class PhotoPickerHelper {
  static final ImagePicker _picker = ImagePicker();

  static Future<PickedPhotoData?> pickFromSource(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 82,
    );
    if (file == null) return null;
    final Uint8List bytes = await file.readAsBytes();
    final String name =
        file.name.trim().isNotEmpty ? file.name.trim() : 'photo.jpg';
    return PickedPhotoData(bytes: bytes, filename: name);
  }
}
