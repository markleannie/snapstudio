class CameraPermissionError implements Exception {
  const CameraPermissionError({
    required this.permanentlyDenied,
    required this.restricted,
  });

  final bool permanentlyDenied;
  final bool restricted;

  @override
  String toString() {
    if (restricted) {
      return 'Camera access is restricted on this device.';
    }
    if (permanentlyDenied) {
      return 'Camera access is turned off. Open Settings to allow SNAPSTUDIO to use your camera.';
    }
    return 'Camera permission is needed to enter the booth.';
  }
}
