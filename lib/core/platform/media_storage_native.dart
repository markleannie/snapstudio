import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

import 'camera_permission_error.dart';

Future<String> saveImageBytes(
  Uint8List bytes, {
  required String fileName,
  bool temporary = false,
}) async {
  final root = temporary
      ? await getTemporaryDirectory()
      : await getApplicationDocumentsDirectory();
  final directory = Directory(
    '${root.path}/${temporary ? 'previews' : 'creations'}',
  );
  await directory.create(recursive: true);
  final file = File('${directory.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

Future<Uint8List> readImageBytes(String reference) =>
    File(reference).readAsBytes();

Future<void> deleteImage(String reference) async {
  final file = File(reference);
  if (await file.exists()) await file.delete();
}

Future<bool> imageExists(String reference) => File(reference).exists();

ImageProvider<Object> imageProvider(String reference) =>
    FileImage(File(reference));

Future<void> shareImage(String reference, {String? title}) => SharePlus.instance
    .share(ShareParams(files: [XFile(reference)], title: title));

Future<void> saveImageToDevice(String reference) => Gal.putImage(reference);

bool get isBrowser => false;

bool get cameraIsSupported => Platform.isAndroid || Platform.isIOS;

Future<void> requestCameraPermission() async {
  final permission = await Permission.camera.request();
  if (!permission.isGranted) {
    throw CameraPermissionError(
      permanentlyDenied: permission.isPermanentlyDenied,
      restricted: permission.isRestricted,
    );
  }
}

Future<bool> openCameraSettings() => openAppSettings();
