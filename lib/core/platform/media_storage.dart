import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'media_storage_native.dart'
    if (dart.library.html) 'media_storage_web.dart'
    as implementation;

Future<String> saveImageBytes(
  Uint8List bytes, {
  required String fileName,
  bool temporary = false,
}) => implementation.saveImageBytes(
  bytes,
  fileName: fileName,
  temporary: temporary,
);

Future<Uint8List> readImageBytes(String reference) =>
    implementation.readImageBytes(reference);

Future<void> deleteImage(String reference) =>
    implementation.deleteImage(reference);

Future<bool> imageExists(String reference) =>
    implementation.imageExists(reference);

ImageProvider<Object> imageProvider(String reference) =>
    implementation.imageProvider(reference);

Future<void> shareImage(String reference, {String? title}) =>
    implementation.shareImage(reference, title: title);

Future<void> saveImageToDevice(String reference) =>
    implementation.saveImageToDevice(reference);

bool get isBrowser => implementation.isBrowser;

bool get cameraIsSupported => implementation.cameraIsSupported;

Future<void> requestCameraPermission() =>
    implementation.requestCameraPermission();

Future<bool> openCameraSettings() => implementation.openCameraSettings();
