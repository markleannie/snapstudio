import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/studio_models.dart';
import '../../../core/platform/media_storage.dart';
import '../../../core/state/studio_state.dart';
import '../../../core/theme/studio_theme.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});
  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  bool _loading = true;
  bool _running = false;
  bool _reviewing = false;
  bool _flash = false;
  bool _screenFlashMode = false;
  bool _screenFlash = false;
  bool _flashFrame = false;
  bool _closing = false;
  double _zoom = 1;
  double _maxZoom = 1;
  int? _retakeIndex;
  int? _countdown;
  final GlobalKey _previewKey = GlobalKey();
  String? _cameraError;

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

  Future<void> _initializeCamera() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _cameraError = null;
      });
    }
    try {
      if (!cameraIsSupported) {
        _cameraError = 'Camera capture is not available on this device.';
        return;
      }
      await requestCameraPermission();
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        throw StateError('No camera was found on this device.');
      }
      if (_state.preferFrontCamera) {
        final frontIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
        );
        _cameraIndex = frontIndex >= 0 ? frontIndex : 0;
      } else {
        final backIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
        );
        _cameraIndex = backIndex >= 0 ? backIndex : 0;
      }
      _cameraIndex = _cameraIndex.clamp(0, _cameras.length - 1);
      await _startController(_cameras[_cameraIndex]);
    } catch (error) {
      if (mounted) {
        setState(
          () => _cameraError = error.toString().replaceFirst('Bad state: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startController(CameraDescription camera) async {
    final old = _controller;
    _controller = null;
    if (old != null) await old.dispose();
    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    _controller = controller;
    await controller.initialize();
    try {
      _maxZoom = await controller.getMaxZoomLevel();
    } catch (_) {
      _maxZoom = 1;
    }
    _zoom = 1;
    try {
      await controller.setFlashMode(_flash ? FlashMode.torch : FlashMode.off);
    } catch (_) {
      // Some browser cameras do not expose torch controls. Keep the preview
      // available so capture and camera switching still work.
      _flash = false;
      _screenFlashMode = false;
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _controller?.dispose();
      _controller = null;
      if (mounted) {
        setState(() {
          _running = false;
          _countdown = null;
        });
      }
    } else if (state == AppLifecycleState.resumed &&
        _cameras.isNotEmpty &&
        mounted) {
      _initializeCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _switchCamera() async {
    if (_running) return;
    if (_cameras.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No alternate camera is available.')),
      );
      return;
    }
    setState(() => _loading = true);
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    try {
      await _startController(_cameras[_cameraIndex]);
      if (!mounted) return;
      await context.read<StudioState>().setCameraPreference(
        _cameras[_cameraIndex].lensDirection == CameraLensDirection.front,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not switch camera: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera is still starting. Try again.')),
      );
      return;
    }
    if (_flash && _screenFlashMode) {
      setState(() {
        _flash = false;
        _screenFlashMode = false;
      });
      return;
    }
    try {
      final next = !_flash;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) {
        setState(() {
          _flash = next;
          _screenFlashMode = false;
        });
      }
    } catch (_) {
      if (mounted && !_flash) {
        setState(() {
          _flash = true;
          _screenFlashMode = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Using screen flash; camera torch is unavailable.'),
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not turn off the flash.')),
        );
      }
    }
  }

  void _closeCapture() {
    if (_closing) return;
    _closing = true;
    final controller = _controller;
    _controller = null;
    _running = false;
    _countdown = null;
    GoRouter.of(context).go('/booth');
    if (controller != null) unawaited(controller.dispose());
  }

  Future<void> _runSequence() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _running) {
      return;
    }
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
    for (var index = 0; index < total && mounted && !_closing; index++) {
      for (var remaining = _state.captureTimer; remaining > 0; remaining--) {
        if (!mounted || _closing) return;
        setState(() => _countdown = remaining);
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      if (!mounted || _closing) return;
      if (!controller.value.isInitialized) {
        setState(() {
          _running = false;
          _countdown = null;
        });
        return;
      }
      try {
        if (_flash && _screenFlashMode) {
          setState(() => _screenFlash = true);
          await Future<void>.delayed(const Duration(milliseconds: 450));
          if (!mounted || _closing) return;
        }
        final capture = await controller.takePicture();
        if (!mounted || _closing) return;
        if (_screenFlash && mounted) setState(() => _screenFlash = false);
        final savedPath = await saveImageBytes(
          await capture.readAsBytes(),
          fileName: '${const Uuid().v4()}.jpg',
          temporary: true,
        );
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
        if (mounted) setState(() => _flashFrame = false);
        await Future<void>.delayed(const Duration(milliseconds: 440));
      } catch (error) {
        if (mounted && _screenFlash) setState(() => _screenFlash = false);
        if (mounted) {
          setState(() {
            _running = false;
            _countdown = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not capture this frame: $error')),
          );
        }
        return;
      }
    }
    if (mounted) {
      setState(() {
        _running = false;
        _countdown = null;
        _reviewing = _state.sessionFrames.length >= _state.shotCount;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<StudioState>();
    final template = state.selectedTemplate;
    final filter = state.selectedFilter;
    final controller = _controller;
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
                    onPressed: _closeCapture,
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
                    tooltip: _flash ? 'Turn flash off' : 'Turn flash on',
                    onPressed: _toggleFlash,
                    icon: Icon(
                      _flash ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Switch camera',
                    onPressed: _switchCamera,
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
                      if (controller != null && controller.value.isInitialized)
                        ColorFiltered(
                          colorFilter: _filterMatrix(
                            filter,
                            state.filterIntensity,
                          ),
                          child: CameraPreview(
                            key: _previewKey,
                            controller,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (details) {
                                final box =
                                    _previewKey.currentContext
                                            ?.findRenderObject()
                                        as RenderBox?;
                                if (box != null) {
                                  final point = details.localPosition;
                                  controller
                                      .setFocusPoint(
                                        Offset(
                                          (point.dx / box.size.width).clamp(
                                            0.0,
                                            1.0,
                                          ),
                                          (point.dy / box.size.height).clamp(
                                            0.0,
                                            1.0,
                                          ),
                                        ),
                                      )
                                      .catchError((_) {});
                                }
                              },
                            ),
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
                                          onPressed: _initializeCamera,
                                          child: const Text('Try again'),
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
                      if (controller != null &&
                          controller.value.isInitialized) ...[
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
                              Text(
                                'TAP TO FOCUS',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .8),
                                  fontSize: 9,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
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
                                      color: Colors.black.withValues(
                                        alpha: .38,
                                      ),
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
                                            onChanged: (value) async {
                                              setState(() => _zoom = value);
                                              try {
                                                await controller.setZoomLevel(
                                                  value,
                                                );
                                              } catch (_) {}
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
                      if (_flashFrame || _screenFlash)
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
                              onContinue: () => context.go('/edit'),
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
                      onTap: _running ? null : _runSequence,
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
