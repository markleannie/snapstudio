import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

import '../../../core/platform/media_storage.dart';

enum TorchAvailability { unknown, available, unavailable }

typedef CameraListLoader = Future<List<CameraDescription>> Function();
typedef CameraPermissionRequester = Future<void> Function();
typedef CameraControllerFactory =
    CameraController Function(CameraDescription camera);

class BoothCameraSession {
  BoothCameraSession({
    CameraListLoader? loadCameras,
    CameraPermissionRequester? requestPermission,
    CameraControllerFactory? createController,
  }) : _loadCameras = loadCameras ?? availableCameras,
       _requestPermission = requestPermission ?? requestCameraPermission,
       _createController = createController ?? _defaultControllerFactory;

  final CameraListLoader _loadCameras;
  final CameraPermissionRequester _requestPermission;
  final CameraControllerFactory _createController;

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = -1;
  bool _disposed = false;
  TorchAvailability _torchAvailability = TorchAvailability.unknown;
  Object? _torchError;
  Future<void> _operationTail = Future<void>.value();

  CameraController? get controller => _controller;
  List<CameraDescription> get cameras => List.unmodifiable(_cameras);
  int get cameraIndex => _cameraIndex;
  bool get isInitialized => _controller?.value.isInitialized ?? false;
  bool get torchEnabled => _controller?.value.flashMode == FlashMode.torch;
  TorchAvailability get torchAvailability => _torchAvailability;
  Object? get torchError => _torchError;

  bool get hasAlternateFacingCamera {
    if (_cameraIndex < 0 || _cameraIndex >= _cameras.length) return false;
    final direction = _cameras[_cameraIndex].lensDirection;
    final alternate = direction == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    return _cameras.any((camera) => camera.lensDirection == alternate);
  }

  Future<void> initialize({required bool preferFrontCamera}) =>
      _serialize(() async {
        _ensureUsable();
        if (isInitialized) return;

        await _requestPermission();
        _cameras = await _loadCameras();
        if (_cameras.isEmpty) {
          throw StateError('No camera was found on this device.');
        }

        final preferredDirection = preferFrontCamera
            ? CameraLensDirection.front
            : CameraLensDirection.back;
        final preferredIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == preferredDirection,
        );
        final startIndex = preferredIndex < 0 ? 0 : preferredIndex;
        final candidates = [
          startIndex,
          for (var index = 0; index < _cameras.length; index++)
            if (index != startIndex) index,
        ];

        Object? lastError;
        StackTrace? lastStack;
        for (final index in candidates) {
          try {
            await _openCamera(index);
            return;
          } catch (error, stack) {
            lastError = error;
            lastStack = stack;
          }
        }
        Error.throwWithStackTrace(
          StateError('Could not initialize any available camera: $lastError'),
          lastStack!,
        );
      });

  Future<void> switchFacingCamera() => _serialize(() async {
    _ensureUsable();
    final oldController = _controller;
    if (oldController == null || !oldController.value.isInitialized) {
      throw StateError('Camera is not ready to switch.');
    }

    final oldIndex = _cameraIndex;
    final oldDescription = _cameras[oldIndex];
    final targetDirection =
        oldDescription.lensDirection == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    final targetIndex = _cameras.indexWhere(
      (camera) => camera.lensDirection == targetDirection,
    );
    if (targetIndex < 0) {
      throw StateError(
        targetDirection == CameraLensDirection.front
            ? 'This device does not expose a front camera.'
            : 'This device does not expose a rear camera.',
      );
    }

    final keepTorchEnabled = torchEnabled;
    _controller = null;
    await oldController.dispose();
    try {
      await _openCamera(targetIndex, torchEnabled: keepTorchEnabled);
    } catch (switchError, switchStack) {
      try {
        await _openCamera(oldIndex, torchEnabled: keepTorchEnabled);
      } catch (restoreError) {
        throw StateError(
          'Could not switch cameras ($switchError), and the previous camera '
          'could not be restored ($restoreError).',
        );
      }
      Error.throwWithStackTrace(switchError, switchStack);
    }
  });

  Future<void> setTorchEnabled(bool enabled) => _serialize(() async {
    _ensureUsable();
    final controller = _requireController();
    if (enabled && _torchAvailability == TorchAvailability.unavailable) {
      throw StateError('Flash torch is not supported by this camera.');
    }
    if (torchEnabled == enabled) return;
    try {
      await controller.setFlashMode(enabled ? FlashMode.torch : FlashMode.off);
      if (enabled) _torchAvailability = TorchAvailability.available;
      _torchError = null;
    } catch (error) {
      if (enabled) _torchAvailability = TorchAvailability.unavailable;
      _torchError = error;
      rethrow;
    }
  });

  Future<double> getMaxZoomLevel() => _serialize(() async {
    _ensureUsable();
    return _requireController().getMaxZoomLevel();
  });

  Future<void> setZoomLevel(double zoom) => _serialize(() async {
    _ensureUsable();
    await _requireController().setZoomLevel(zoom);
  });

  Future<void> setFocusPoint(Offset point) => _serialize(() async {
    _ensureUsable();
    final controller = _requireController();
    if (!controller.value.focusPointSupported) {
      throw StateError('Tap to focus is not supported by this camera.');
    }
    await controller.setFocusPoint(point);
  });

  Future<XFile> takePicture() => _serialize(() async {
    _ensureUsable();
    return _requireController().takePicture();
  });

  Future<void> release() => _serialize(() async {
    final controller = _controller;
    _controller = null;
    _torchAvailability = TorchAvailability.unknown;
    _torchError = null;
    if (controller != null) await controller.dispose();
  });

  Future<void> dispose() => _serialize(() async {
    if (_disposed) return;
    _disposed = true;
    final controller = _controller;
    _controller = null;
    if (controller != null) await controller.dispose();
  });

  Future<void> _openCamera(int index, {bool torchEnabled = false}) async {
    final controller = _createController(_cameras[index]);
    try {
      await controller.initialize();
      if (!controller.value.isInitialized) {
        throw StateError('The camera did not finish initializing.');
      }
    } catch (_) {
      await controller.dispose();
      rethrow;
    }

    _controller = controller;
    _cameraIndex = index;
    _torchAvailability = TorchAvailability.unknown;
    _torchError = null;
    try {
      await controller.setFlashMode(
        torchEnabled ? FlashMode.torch : FlashMode.off,
      );
      if (torchEnabled) _torchAvailability = TorchAvailability.available;
    } catch (error) {
      _torchAvailability = TorchAvailability.unavailable;
      _torchError = error;
    }
  }

  CameraController _requireController() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw StateError('Camera is not initialized.');
    }
    return controller;
  }

  void _ensureUsable() {
    if (_disposed) throw StateError('Camera session has been disposed.');
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final previous = _operationTail;
    final result = Completer<T>();
    final turnFinished = Completer<void>();
    _operationTail = turnFinished.future;
    unawaited(() async {
      await previous;
      try {
        result.complete(await action());
      } catch (error, stack) {
        result.completeError(error, stack);
      } finally {
        turnFinished.complete();
      }
    }());
    return result.future;
  }

  static CameraController _defaultControllerFactory(CameraDescription camera) =>
      CameraController(camera, ResolutionPreset.high, enableAudio: false);
}
