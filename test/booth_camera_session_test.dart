import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapstudio/features/booth/services/booth_camera_session.dart';

const _front = CameraDescription(
  name: 'front',
  lensDirection: CameraLensDirection.front,
  sensorOrientation: 90,
);
const _rear = CameraDescription(
  name: 'rear',
  lensDirection: CameraLensDirection.back,
  sensorOrientation: 90,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'initialization chooses preference and coalesces duplicate starts',
    () async {
      var cameraLoads = 0;
      final controllers = <_FakeCameraController>[];
      final session = BoothCameraSession(
        loadCameras: () async {
          cameraLoads++;
          return const [_rear, _front];
        },
        requestPermission: () async {},
        createController: (camera) {
          final controller = _FakeCameraController(camera);
          controllers.add(controller);
          return controller;
        },
      );
      addTearDown(session.dispose);

      await Future.wait([
        session.initialize(preferFrontCamera: true),
        session.initialize(preferFrontCamera: true),
      ]);

      expect(cameraLoads, 1);
      expect(controllers, hasLength(1));
      expect(
        session.controller?.description.lensDirection,
        CameraLensDirection.front,
      );
      expect(session.isInitialized, isTrue);
    },
  );

  test(
    'camera switching serializes and disposes the previous controller',
    () async {
      final controllers = <_FakeCameraController>[];
      final session = BoothCameraSession(
        loadCameras: () async => const [_front, _rear],
        requestPermission: () async {},
        createController: (camera) {
          final controller = _FakeCameraController(camera);
          controllers.add(controller);
          return controller;
        },
      );
      addTearDown(session.dispose);

      await session.initialize(preferFrontCamera: true);
      final initial = controllers.single;
      await Future.wait([
        session.switchFacingCamera(),
        session.switchFacingCamera(),
      ]);

      expect(initial.disposed, isTrue);
      expect(session.isInitialized, isTrue);
      expect(
        session.controller?.description.lensDirection,
        CameraLensDirection.front,
      );
      expect(controllers, hasLength(3));
    },
  );

  test('failed switch restores the previous live camera', () async {
    var failRearInitialization = true;
    final controllers = <_FakeCameraController>[];
    final session = BoothCameraSession(
      loadCameras: () async => const [_front, _rear],
      requestPermission: () async {},
      createController: (camera) {
        final controller = _FakeCameraController(
          camera,
          failInitialize:
              camera.lensDirection == CameraLensDirection.back &&
              failRearInitialization,
        );
        controllers.add(controller);
        if (camera.lensDirection == CameraLensDirection.back) {
          failRearInitialization = false;
        }
        return controller;
      },
    );
    addTearDown(session.dispose);

    await session.initialize(preferFrontCamera: true);
    await expectLater(
      session.switchFacingCamera(),
      throwsA(isA<CameraException>()),
    );

    expect(controllers[1].disposed, isTrue);
    expect(
      session.controller?.description.lensDirection,
      CameraLensDirection.front,
    );
    expect(session.isInitialized, isTrue);
  });

  test('unsupported torch never reports itself as enabled', () async {
    late _FakeCameraController controller;
    final session = BoothCameraSession(
      loadCameras: () async => const [_front],
      requestPermission: () async {},
      createController: (camera) {
        controller = _FakeCameraController(camera, supportsTorch: false);
        return controller;
      },
    );
    addTearDown(session.dispose);
    await session.initialize(preferFrontCamera: true);

    await expectLater(
      session.setTorchEnabled(true),
      throwsA(isA<CameraException>()),
    );
    expect(session.torchAvailability, TorchAvailability.unavailable);
    expect(session.torchEnabled, isFalse);
    expect(controller.torchAttempts, 1);
    await expectLater(
      session.setTorchEnabled(true),
      throwsA(isA<StateError>()),
    );
    expect(controller.torchAttempts, 1);
  });
}

class _FakeCameraController extends CameraController {
  _FakeCameraController(
    CameraDescription description, {
    this.supportsTorch = true,
    this.failInitialize = false,
  }) : super(description, ResolutionPreset.high, enableAudio: false);

  final bool supportsTorch;
  final bool failInitialize;
  bool disposed = false;
  int torchAttempts = 0;

  @override
  Future<void> initialize() async {
    if (failInitialize) {
      throw CameraException('initializeFailed', 'Test camera failed to start.');
    }
    value = value.copyWith(
      isInitialized: true,
      previewSize: const Size(640, 480),
      focusPointSupported: true,
    );
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {
    if (mode == FlashMode.torch) {
      torchAttempts++;
      if (!supportsTorch) {
        throw CameraException('torchUnavailable', 'Torch not available.');
      }
    }
    value = value.copyWith(flashMode: mode);
  }

  @override
  Future<double> getMaxZoomLevel() async => 4;

  @override
  Future<void> setZoomLevel(double zoom) async {}

  @override
  Future<void> setFocusPoint(Offset? point) async {}

  @override
  Future<XFile> takePicture() async => XFile.fromData(Uint8List(0));

  @override
  Widget buildPreview() => const SizedBox.expand();

  @override
  Future<void> dispose() async {
    disposed = true;
    await super.dispose();
  }
}
