import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/models/studio_models.dart';
import '../../../core/platform/media_storage.dart';
import '../../../core/services/composition_service.dart';
import '../../../core/state/studio_state.dart';
import '../../../core/theme/studio_theme.dart';
import '../../../shared/widgets/studio_shell.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  String? _preview;
  bool _rendering = false;
  bool _renderQueued = false;
  bool _saved = false;
  double _intensity = .75;
  late final StudioState _studio;
  late final TextEditingController _captionController;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    _studio = context.read<StudioState>();
    _intensity = _studio.filterIntensity;
    _captionController = TextEditingController(text: _studio.caption);
    _renderPreview();
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _captionController.dispose();
    if (_saved) _studio.cleanupSessionFiles();
    super.dispose();
  }

  void _schedulePreview() {
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(milliseconds: 450), _renderPreview);
  }

  Future<void> _renderPreview() async {
    if (_rendering) {
      _renderQueued = true;
      return;
    }
    setState(() => _rendering = true);
    try {
      final state = context.read<StudioState>();
      final bytes = await CompositionService.render(
        photoPaths: state.sessionFrames.map((frame) => frame.path).toList(),
        template: state.compositionTemplate,
        filter: state.selectedFilter,
        intensity: _intensity,
        caption: state.caption,
        stickers: state.stickerLayers,
      );
      final preview = await saveImageBytes(
        bytes,
        fileName: 'snapstudio-preview.jpg',
        temporary: true,
      );
      if (mounted) setState(() => _preview = preview);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not preview strip: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _rendering = false);
        if (_renderQueued) {
          _renderQueued = false;
          _renderPreview();
        }
      }
    }
  }

  Future<void> _save() async {
    try {
      final path = await context.read<StudioState>().saveComposition();
      if (!mounted) return;
      setState(() => _saved = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your photo strip is saved in Gallery.')),
      );
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        builder: (sheetContext) => _SavedActionsSheet(
          path: path,
          onGallery: () {
            Navigator.pop(sheetContext);
            context.go('/gallery');
          },
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save this strip: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<StudioState>();
    return Scaffold(
      backgroundColor: StudioColors.canvas,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go('/capture'),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Make it yours'),
        actions: [
          TextButton(
            onPressed: () => context.go('/booth'),
            child: const Text('Start over'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      height: 420,
                      width: 245,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: state.selectedTemplate.background,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x18000000),
                            blurRadius: 15,
                            offset: Offset(0, 7),
                          ),
                        ],
                      ),
                      child: _preview == null
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: StudioColors.pink,
                              ),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: Image(
                                image: imageProvider(_preview!),
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      '${state.selectedTemplate.name.toUpperCase()}  ·  ${state.sessionFrames.length} FRAMES',
                      style: const TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: StudioColors.muted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeading('Choose your layout'),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 60,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: BoothTemplate.all.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final template = BoothTemplate.all[index];
                        final active = template.id == state.selectedTemplateId;
                        return ChoiceChip(
                          label: Text(template.name),
                          selected: active,
                          selectedColor: StudioColors.blush,
                          side: BorderSide(
                            color: active
                                ? StudioColors.pink
                                : StudioColors.line,
                          ),
                          onSelected: (_) async {
                            await context.read<StudioState>().configure(
                              templateId: template.id,
                            );
                            await _renderPreview();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 15),
                  const SectionHeading('A little color'),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: StudioFilter.all.map((filter) {
                      final active = filter.name == state.selectedFilterName;
                      return InkWell(
                        onTap: () async {
                          await context.read<StudioState>().configure(
                            filterName: filter.name,
                          );
                          await _renderPreview();
                        },
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: active ? StudioColors.blush : Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: active
                                  ? StudioColors.pink
                                  : StudioColors.line,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: filter.tone,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                filter.name,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Filter strength',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${(_intensity * 100).round()}%',
                        style: const TextStyle(
                          color: StudioColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _intensity,
                    onChanged: (value) => setState(() => _intensity = value),
                    onChangeEnd: (value) async {
                      await context.read<StudioState>().setFilterIntensity(
                        value,
                      );
                      await _renderPreview();
                    },
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 17,
                        color: StudioColors.lilac,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          _rendering
                              ? 'Refreshing your preview…'
                              : 'Everything stays on your device.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: StudioColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const SectionHeading('Add a little note'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _captionController,
                    maxLength: 32,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Write a tiny memory…',
                      filled: true,
                      fillColor: Colors.white,
                      counterStyle: const TextStyle(color: StudioColors.muted),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: StudioColors.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: StudioColors.line),
                      ),
                    ),
                    onChanged: (value) {
                      _studio.setCaption(value);
                      _schedulePreview();
                    },
                  ),
                  const SizedBox(height: 12),
                  const SectionHeading('Add a sticker'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['heart', 'flower', 'sparkle', 'bow', 'cloud']
                        .map(
                          (name) => _StickerChoice(
                            name: name,
                            onSelected: _toggleSticker,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
              child: SoftButton(
                label: state.busy
                    ? 'Saving…'
                    : (_saved
                          ? 'Saved · save another copy'
                          : 'Save your strip'),
                icon: Icons.favorite_rounded,
                onPressed: state.busy ? null : _save,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleSticker(String name) {
    _studio.toggleSticker(name);
    _schedulePreview();
  }
}

class _StickerChoice extends StatelessWidget {
  const _StickerChoice({required this.name, required this.onSelected});
  final String name;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final active = context.watch<StudioState>().stickerLayers.contains(name);
    return ChoiceChip(
      label: Text(switch (name) {
        'heart' => '♡  Heart',
        'flower' => '✿  Flower',
        'sparkle' => '✦  Sparkle',
        'bow' => '୨୧  Bow',
        _ => '☁  Cloud',
      }),
      selected: active,
      selectedColor: StudioColors.blush,
      side: BorderSide(color: active ? StudioColors.pink : StudioColors.line),
      onSelected: (_) => onSelected(name),
    );
  }
}

class _SavedActionsSheet extends StatelessWidget {
  const _SavedActionsSheet({required this.path, required this.onGallery});
  final String path;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: StudioColors.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'It’s a keeper.',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your strip is ready to save or share.',
            style: TextStyle(color: StudioColors.muted),
          ),
          const SizedBox(height: 18),
          SoftButton(
            label: isBrowser ? 'Download image' : 'Save to Photos',
            icon: Icons.download_rounded,
            onPressed: () async {
              try {
                await saveImageToDevice(path);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isBrowser ? 'Image download started.' : 'Saved to Photos.',
                      ),
                    ),
                  );
                }
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not save image: $error')),
                  );
                }
              }
            },
          ),
          const SizedBox(height: 9),
          SoftButton(
            label: 'Share strip',
            icon: Icons.ios_share_rounded,
            secondary: true,
            onPressed: () => shareImage(path, title: 'My SNAPSTUDIO strip'),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: onGallery, child: const Text('Go to gallery')),
        ],
      ),
    ),
  );
}
