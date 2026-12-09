import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/platform/camera_permission_error.dart';
import '../../../core/models/studio_models.dart';
import '../../../core/platform/media_storage.dart';
import '../../../core/state/studio_state.dart';
import '../../../core/theme/studio_theme.dart';
import '../services/booth_camera_session.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});
  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen>
    with WidgetsBindingObserver {
  final BoothCameraSession _cameraSession = BoothCameraSession();
  bool _loading = true;
  int _cameraWorkCount = 0;
  bool _running = false;
  bool _reviewing = false;
  bool _flashFrame = false;
  bool _closing = false;
  bool _torchBusy = false;
  bool _appActive = true;
  double _zoom = 1;
  double _maxZoom = 1;
  int? _retakeIndex;
  int? _countdown;
  int _sequenceId = 0;
  final GlobalKey _previewKey = GlobalKey();
  String? _cameraError;
  bool _permissionPermanentlyDenied = false;
  CameraController? _observedController;
  Future<void> _lifecycleOperation = Future<void>.value();

  StudioState get _state => context.read<StudioState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reviewing =
        _state.sessionFrames.length >= _state.shotCount &&
        _state.sessionFrames.isNotEmpty;
    _initializeCamera();
  }

  void _beginCameraWork() {
    _cameraWorkCount++;
    if (mounted) setState(() => _loading = true);
  }

  void _endCameraWork() {
    _cameraWorkCount = (_cameraWorkCount - 1).clamp(0, 1 << 20).toInt();
    if (mounted) setState(() => _loading = _cameraWorkCount > 0);
  }

  Future<void> _initializeCamera() async {
    if (!mounted || _closing || !_appActive) return;
    _beginCameraWork();
    try {
      if (!cameraIsSupported) {
        throw UnsupportedError(
          'Camera capture is available on Android, iOS, and supported browsers.',
        );
      }
      if (mounted) {
        setState(() {
          _cameraError = null;
          _permissionPermanentlyDenied = false;
        });
      }
      await _cameraSession.initialize(
        preferFrontCamera: _state.preferFrontCamera,
      );
      _bindControllerListener();
      if (!mounted || _closing || !_appActive) return;
      try {
        _maxZoom = await _cameraSession.getMaxZoomLevel();
      } catch (error) {
        _maxZoom = 1;
        debugPrint('Camera zoom controls are unavailable: $error');
      }
      _zoom = 1;
    } catch (error) {
      if (mounted && _appActive && !_closing) {
        setState(() {
          _cameraError = error.toString().replaceFirst('Bad state: ', '');
          _permissionPermanentlyDenied =
              error is CameraPermissionError && error.permanentlyDenied;
        });
      }
    } finally {
      _endCameraWork();
    }
  }

  void _bindControllerListener() {
    final next = _cameraSession.controller;
    if (identical(next, _observedController)) return;
    _observedController?.removeListener(_onControllerChanged);
    _observedController = next;
    next?.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    final description = _observedController?.value.errorDescription;
    if (!mounted || description == null || description == _cameraError) return;
    setState(() => _cameraError = description);
    _sequenceId++;
    _running = false;
    _countdown = null;
    unawaited(_releaseAfterCameraError());
  }

  Future<void> _releaseAfterCameraError() async {
    _beginCameraWork();
    try {
      await _cameraSession.release();
      _bindControllerListener();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'SNAPSTUDIO camera',
          context: ErrorDescription('while releasing a failed camera'),
        ),
      );
    } finally {
      _endCameraWork();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _appActive = false;
      _sequenceId++;
      _running = false;
      _countdown = null;
      _lifecycleOperation = _releaseForLifecycle();
    } else if (state == AppLifecycleState.resumed && mounted && !_closing) {
      _appActive = true;
      _lifecycleOperation = _resumeAfterLifecycle(_lifecycleOperation);
    }
  }

  Future<void> _releaseForLifecycle() async {
    _beginCameraWork();
    try {
      await _cameraSession.release();
      _bindControllerListener();
    } catch (error, stack) {
      if (mounted) {
        setState(() => _cameraError = 'Could not release the camera: $error');
      }
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'SNAPSTUDIO camera',
          context: ErrorDescription('while pausing the camera'),
        ),
      );
    } finally {
      _endCameraWork();
    }
  }

  Future<void> _resumeAfterLifecycle(Future<void> previous) async {
    await previous;
    if (mounted && _appActive && !_closing) await _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sequenceId++;
    _observedController?.removeListener(_onControllerChanged);
    unawaited(
      _cameraSession.dispose().catchError((Object error, StackTrace stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'SNAPSTUDIO camera',
            context: ErrorDescription('while disposing the camera session'),
          ),
        );
      }),
    );
    super.dispose();
  }

  Future<void> _switchCamera() async {
    if (_running || _loading || _closing) return;
    _beginCameraWork();
    try {
      await _cameraSession.switchFacingCamera();
      _bindControllerListener();
      if (!mounted) return;
      await context.read<StudioState>().setCameraPreference(
        _cameraSession.controller?.description.lensDirection ==
            CameraLensDirection.front,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not switch camera: $error')),
        );
      }
    } finally {
      _endCameraWork();
    }
  }

  Future<void> _toggleFlash() async {
    if (_torchBusy || _loading || _closing) return;
    if (!_cameraSession.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera is still starting. Try again.')),
      );
      return;
    }
    if (!_cameraSession.torchEnabled &&
        _cameraSession.torchAvailability == TorchAvailability.unavailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Flash torch is not supported by this camera.'),
        ),
      );
      return;
    }
    final enable = !_cameraSession.torchEnabled;
    setState(() => _torchBusy = true);
    try {
      await _cameraSession.setTorchEnabled(enable);
    } catch (error) {
      if (mounted) {
        final message =
            _cameraSession.torchAvailability == TorchAvailability.unavailable
            ? 'Flash torch is not supported by this camera.'
            : 'Could not ${enable ? 'turn on' : 'turn off'} the flash: $error';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _torchBusy = false);
    }
  }

  Future<void> _closeCapture() => _leaveCapture('/booth');

  Future<void> _continueToEdit() => _leaveCapture('/edit');

  Future<void> _leaveCapture(String destination) async {
    if (_closing) return;
    _closing = true;
    _sequenceId++;
    _running = false;
    _countdown = null;
    _beginCameraWork();
    try {
      await _cameraSession.dispose();
      _bindControllerListener();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'SNAPSTUDIO camera',
          context: ErrorDescription('while leaving the camera screen'),
        ),
      );
    } finally {
      _endCameraWork();
    }
    if (mounted) GoRouter.of(context).go(destination);
  }

  Future<void> _runSequence() async {
    if (!_cameraSession.isInitialized ||
        _running ||
        _loading ||
        _closing ||
        !_appActive) {
      if (mounted && !_cameraSession.isInitialized) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wait for the camera to be ready.')),
        );
      }
      return;
    }
    final sequence = ++_sequenceId;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _running = true;
      _reviewing = false;
    });
    final retake = _retakeIndex;
    final total = retake == null
        ? (_state.shotCount - _state.sessionFrames.length).clamp(
            0,
            _state.shotCount,
          )
        : 1;
    try {
      for (
        var index = 0;
        index < total && _isCurrentSequence(sequence);
        index++
      ) {
        for (var remaining = _state.captureTimer; remaining > 0; remaining--) {
          if (!_isCurrentSequence(sequence)) return;
          setState(() => _countdown = remaining);
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        if (!_isCurrentSequence(sequence) || !_cameraSession.isInitialized) {
          return;
        }
        try {
          final capture = await _cameraSession.takePicture();
          if (!_isCurrentSequence(sequence)) return;
          final bytes = await capture.readAsBytes();
          if (!_isCurrentSequence(sequence)) return;
          final savedPath = await saveImageBytes(
            bytes,
            fileName: '${const Uuid().v4()}.jpg',
            temporary: true,
          );
          if (!_isCurrentSequence(sequence)) {
            await deleteImage(savedPath);
            return;
          }
          if (retake != null) {
            _state.replaceFrame(retake, savedPath);
            _retakeIndex = null;
          } else {
            _state.addFrame(savedPath);
          }
          if (_state.haptics) HapticFeedback.lightImpact();
          if (_state.soundEffects) SystemSound.play(SystemSoundType.click);
          setState(() {
            _countdown = null;
            _flashFrame = true;
          });
          await Future<void>.delayed(const Duration(milliseconds: 170));
          if (_isCurrentSequence(sequence)) {
            setState(() => _flashFrame = false);
          }
          await Future<void>.delayed(const Duration(milliseconds: 440));
        } catch (error) {
          if (_isCurrentSequence(sequence)) {
            messenger.showSnackBar(
              SnackBar(content: Text('Could not capture this frame: $error')),
            );
          }
          return;
        }
      }
      if (_isCurrentSequence(sequence)) {
        setState(() {
          _countdown = null;
          _reviewing = _state.sessionFrames.length >= _state.shotCount;
        });
      }
    } finally {
      if (mounted && sequence == _sequenceId) {
        setState(() {
          _running = false;
          _countdown = null;
        });
      }
    }
  }

  bool _isCurrentSequence(int sequence) =>
      mounted && !_closing && _appActive && sequence == _sequenceId;

  Future<void> _focusAt(Offset point, Size size) async {
    try {
      await _cameraSession.setFocusPoint(
        Offset(
          (point.dx / size.width).clamp(0.0, 1.0),
          (point.dy / size.height).clamp(0.0, 1.0),
        ),
      );
    } catch (error) {
      if (mounted && !_closing) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not focus here: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<StudioState>();
    final messenger = ScaffoldMessenger.of(context);
    final template = state.selectedTemplate;
    final filter = state.selectedFilter;
    final controller = _cameraSession.controller;
    final previewReady =
        controller != null &&
        controller.value.isInitialized &&
        _cameraError == null;
    return Scaffold(
      backgroundColor: const Color(0xFF18151A),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 7, 14, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close booth',
                    onPressed: _closing ? null : () => _closeCapture(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      '${template.name}  ·  ${filter.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip:
                        _cameraSession.torchAvailability ==
                            TorchAvailability.unavailable
                        ? 'Flash torch unavailable'
                        : _cameraSession.torchEnabled
                        ? 'Turn flash off'
                        : 'Turn flash on',
                    onPressed: _loading || _closing || _torchBusy
                        ? null
                        : () => _toggleFlash(),
                    icon: Icon(
                      _cameraSession.torchEnabled
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      color:
                          _cameraSession.torchAvailability ==
                              TorchAvailability.unavailable
                          ? Colors.white38
                          : Colors.white,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Switch camera',
                    onPressed: _loading || _running || _closing
                        ? null
                        : () => _switchCamera(),
                    icon: const Icon(
                      Icons.flip_camera_android_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(27),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (previewReady)
                        ColorFiltered(
                          colorFilter: _filterMatrix(
                            filter,
                            state.filterIntensity,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final previewSize = controller.value.previewSize;
                              if (previewSize == null ||
                                  constraints.maxWidth <= 0 ||
                                  constraints.maxHeight <= 0) {
                                return CameraPreview(
                                  key: _previewKey,
                                  controller,
                                );
                              }
                              final portrait =
                                  MediaQuery.orientationOf(context) ==
                                  Orientation.portrait;
                              final sourceAspect = portrait
                                  ? previewSize.height / previewSize.width
                                  : previewSize.width / previewSize.height;
                              final viewportAspect =
                                  constraints.maxWidth / constraints.maxHeight;
                              final previewWidth = viewportAspect > sourceAspect
                                  ? constraints.maxWidth
                                  : constraints.maxHeight * sourceAspect;
                              final previewHeight = previewWidth / sourceAspect;
                              return ClipRect(
                                child: FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: previewWidth,
                                    height: previewHeight,
                                    child: CameraPreview(
                                      key: _previewKey,
                                      controller,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTapDown:
                                            controller.value.focusPointSupported
                                            ? (details) => _focusAt(
                                                details.localPosition,
                                                Size(
                                                  previewWidth,
                                                  previewHeight,
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      else
                        Container(
                          color: const Color(0xFF29252B),
                          child: Center(
                            child: _loading
                                ? const CircularProgressIndicator(
                                    color: StudioColors.pink,
                                  )
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.no_photography_rounded,
                                        color: Colors.white70,
                                        size: 38,
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: 260,
                                        child: Text(
                                          _cameraError ??
                                              'Starting your camera…',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      if (_cameraError != null &&
                                          cameraIsSupported)
                                        TextButton(
                                          onPressed: _loading
                                              ? null
                                              : () => _initializeCamera(),
                                          child: const Text('Try again'),
                                        ),
                                      if (_permissionPermanentlyDenied)
                                        TextButton(
                                          onPressed: _loading
                                              ? null
                                              : () async {
                                                  try {
                                                    await openCameraSettings();
                                                  } catch (error) {
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            'Could not open Settings: $error',
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  }
                                                },
                                          child: const Text('Open Settings'),
                                        ),
                                      if (_cameraError != null &&
                                          !cameraIsSupported)
                                        TextButton(
                                          onPressed: () => context.go('/booth'),
                                          child: const Text(
                                            'Back to booth setup',
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        ),
                      if (previewReady) ...[
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: CustomPaint(painter: _ViewfinderPainter()),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 14,
                          right: 14,
                          top: 13,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: .35),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${state.sessionFrames.length}/${state.shotCount} frames',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (controller.value.focusPointSupported)
                                Text(
                                  'TAP TO FOCUS',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: .8),
                                    fontSize: 9,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (_maxZoom > 1.05)
                          Positioned(
                            left: 24,
                            right: 24,
                            bottom: 24,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .38),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.zoom_out_rounded,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                  Expanded(
                                    child: Slider(
                                      value: _zoom.clamp(1.0, _maxZoom),
                                      min: 1,
                                      max: _maxZoom,
                                      onChanged: (value) {
                                        setState(() => _zoom = value);
                                        _cameraSession
                                            .setZoomLevel(value)
                                            .catchError((error) {
                                              if (mounted) {
                                                messenger.showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Could not adjust zoom: $error',
                                                    ),
                                                  ),
                                                );
                                              }
                                            });
                                      },
                                    ),
                                  ),
                                  const Icon(
                                    Icons.zoom_in_rounded,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                      if (_countdown != null)
                        Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Text(
                              '$_countdown',
                              key: ValueKey(_countdown),
                              style: const TextStyle(
                                fontSize: 100,
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                shadows: [
                                  Shadow(blurRadius: 20, color: Colors.black45),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_flashFrame)
                        Positioned.fill(
                          child: Container(
                            color: Colors.white.withValues(alpha: .9),
                          ),
                        ),
                      if (_reviewing)
                        Positioned.fill(
                          child: ColoredBox(
                            color: const Color(0xE91B171C),
                            child: _ReviewPanel(
                              frames: state.sessionFrames,
                              onRetake: (index) {
                                setState(() {
                                  _retakeIndex = index;
                                  _reviewing = false;
                                });
                              },
                              onRestart: () {
                                _state.beginSession();
                                setState(() => _reviewing = false);
                              },
                              onContinue: () => _continueToEdit(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (!_reviewing)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 17, 24, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _retakeIndex == null
                            ? (_running
                                  ? 'Hold that pose…'
                                  : 'Find your light, then tap')
                            : 'Let’s try frame ${_retakeIndex! + 1} again',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _running || _loading || _closing
                          ? null
                          : () => _runSequence(),
                      child: Container(
                        width: 68,
                        height: 68,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _running
                                ? StudioColors.pink.withValues(alpha: .6)
                                : StudioColors.pink,
                          ),
                          child: Icon(
                            _running
                                ? Icons.hourglass_top_rounded
                                : Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 75,
                      child: Text(
                        _running ? 'READY…' : 'TAKE PHOTO',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          letterSpacing: .7,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

ColorFilter _filterMatrix(StudioFilter filter, double intensity) {
  final n = intensity.clamp(0, 1);
  final sat = filter.mono ? 1 - n : 1 + (filter.saturation - 1) * n;
  final contrast = 1 + (filter.contrast - 1) * n;
  final r = .213 * (1 - sat), g = .715 * (1 - sat), b = .072 * (1 - sat);
  final warmth = filter.warmth * 35 * n;
  final brightness = filter.brightness * 255 * n;
  final offset = 128 * (1 - contrast) + brightness;
  return ColorFilter.matrix(<double>[
    (r + sat) * contrast,
    g * contrast,
    b * contrast,
    0,
    offset + warmth,
    r * contrast,
    (g + sat) * contrast,
    b * contrast,
    0,
    offset,
    r * contrast,
    g * contrast,
    (b + sat) * contrast,
    0,
    offset - warmth,
    0,
    0,
    0,
    1,
    0,
  ]);
}

class _ViewfinderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .82)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    const length = 20.0;
    for (final x in [0.0, size.width]) {
      for (final y in [0.0, size.height]) {
        final dx = x == 0 ? 1 : -1;
        final dy = y == 0 ? 1 : -1;
        canvas.drawLine(Offset(x, y), Offset(x + dx * length, y), paint);
        canvas.drawLine(Offset(x, y), Offset(x, y + dy * length), paint);
      }
    }
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .14)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      grid,
    );
    canvas.drawLine(
      Offset(size.width * 2 / 3, 0),
      Offset(size.width * 2 / 3, size.height),
      grid,
    );
    canvas.drawLine(
      Offset(0, size.height / 3),
      Offset(size.width, size.height / 3),
      grid,
    );
    canvas.drawLine(
      Offset(0, size.height * 2 / 3),
      Offset(size.width, size.height * 2 / 3),
      grid,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ReviewPanel extends StatelessWidget {
  const _ReviewPanel({
    required this.frames,
    required this.onRetake,
    required this.onRestart,
    required this.onContinue,
  });
  final List<CaptureFrame> frames;
  final ValueChanged<int> onRetake;
  final VoidCallback onRestart;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    child: Column(
      children: [
        const SizedBox(height: 8),
        const Text(
          'Look at those memories.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Tap any frame to take it again.',
          style: TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: frames.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: frames.length > 4 ? 3 : 2,
              mainAxisSpacing: 9,
              crossAxisSpacing: 9,
              childAspectRatio: .82,
            ),
            itemBuilder: (context, index) => Semantics(
              button: true,
              label: 'Retake frame ${index + 1}',
              child: InkWell(
                onTap: () => onRetake(index),
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image(
                        image: imageProvider(frames[index].path),
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.refresh_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 7,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onRestart,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                  minimumSize: const Size(0, 48),
                ),
                child: const Text('Start over'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: onContinue,
                style: FilledButton.styleFrom(
                  backgroundColor: StudioColors.pink,
                  foregroundColor: StudioColors.ink,
                  minimumSize: const Size(0, 48),
                ),
                child: const Text('Make my strip'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
      ],
    ),
  );
}
