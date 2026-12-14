import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Data biner foto hasil pemilihan dari galeri atau kamera.
class PickedPhotoData {
  const PickedPhotoData({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}

/// Kontrak pemilih foto agar dapat diuji secara offline tanpa plugin platform.
abstract class PhotoPickerService {
  Future<PickedPhotoData?> pickFromGallery();

  Future<PickedPhotoData?> pickFromCamera();
}

/// Implementasi [PhotoPickerService] berbasis `image_picker` untuk Android dan Web.
class ImagePickerPhotoService implements PhotoPickerService {
  ImagePickerPhotoService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedPhotoData?> pickFromGallery() => _pick(ImageSource.gallery);

  @override
  Future<PickedPhotoData?> pickFromCamera() => _pick(ImageSource.camera);

  Future<PickedPhotoData?> _pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    return PickedPhotoData(
      bytes: bytes,
      fileName: file.name.isNotEmpty ? file.name : 'dokumentasi.jpg',
    );
  }
}
