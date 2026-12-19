import 'dart:typed_data';
class UploadFile {
  final String name;
  final Uint8List bytes;
  final String mime;
  const UploadFile(this.name, this.bytes, this.mime);
}
