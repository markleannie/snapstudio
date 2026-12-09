import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_database.dart';
import '../../../core/models/studio_models.dart';
import '../../../core/platform/media_storage.dart';
import '../../../core/state/studio_state.dart';
import '../../../core/theme/studio_theme.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<StudioState>();
    final items = state.creations;
    return RefreshIndicator(
      onRefresh: state.refreshGallery,
      color: StudioColors.pink,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
            children: [
              Text(
                'Little keepsakes.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 7),
              Text(
                items.isEmpty
                    ? 'A little journal for the moments you want to keep.'
                    : '${items.length} photo ${items.length == 1 ? 'strip' : 'strips'}  ·  saved on this device',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: StudioColors.muted),
              ),
              const SizedBox(height: 22),
              if (items.isEmpty)
                const _EmptyGallery()
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                    childAspectRatio: .79,
                  ),
                  itemBuilder: (context, index) =>
                      _CreationCard(creation: items[index]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyGallery extends StatelessWidget {
  const _EmptyGallery();
  @override
  Widget build(BuildContext context) => Container(
    height: 278,
    decoration: BoxDecoration(
      color: StudioColors.lavender.withValues(alpha: .35),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: StudioColors.white, width: 1.5),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _EmptyStripArtwork(),
        SizedBox(height: 15),
        Text(
          'Your little memories will live here ♡',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: StudioColors.ink,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 5),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Make your first photo strip and keep it close.',
            textAlign: TextAlign.center,
            style: TextStyle(color: StudioColors.muted, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

class _EmptyStripArtwork extends StatelessWidget {
  const _EmptyStripArtwork();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 152,
    height: 111,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          left: 19,
          top: 8,
          child: Transform.rotate(
            angle: -.13,
            child: _IllustratedStrip(
              colors: const [
                StudioColors.peach,
                StudioColors.lavender,
                StudioColors.mint,
              ],
            ),
          ),
        ),
        Positioned(
          right: 17,
          top: 3,
          child: Transform.rotate(
            angle: .12,
            child: _IllustratedStrip(
              colors: const [StudioColors.blush, StudioColors.butter],
            ),
          ),
        ),
        const Positioned(
          right: 4,
          bottom: 6,
          child: Icon(Icons.auto_awesome_rounded, color: StudioColors.rose),
        ),
        const Positioned(
          left: 4,
          bottom: 17,
          child: Icon(
            Icons.favorite_rounded,
            size: 16,
            color: StudioColors.pink,
          ),
        ),
      ],
    ),
  );
}

class _IllustratedStrip extends StatelessWidget {
  const _IllustratedStrip({required this.colors});
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
    width: 51,
    height: 91,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: StudioColors.white,
      border: Border.all(color: StudioColors.line),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      children: List.generate(
        colors.length,
        (index) => Expanded(
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(
              color: colors[index],
              borderRadius: BorderRadius.circular(3),
            ),
            child: const Icon(
              Icons.favorite_rounded,
              size: 11,
              color: StudioColors.white,
            ),
          ),
        ),
      ),
    ),
  );
}

class _CreationCard extends StatelessWidget {
  const _CreationCard({required this.creation});
  final Creation creation;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          'Open ${BoothTemplate.byId(creation.templateId).name} strip from ${_date(creation.createdAt)}',
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => _CreationDialog(creation: creation),
        ),
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: StudioColors.white,
                  border: Border.all(color: StudioColors.line),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    color: StudioColors.blush,
                    child: Image(
                      image: imageProvider(creation.imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _MissingImage(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              BoothTemplate.byId(creation.templateId).name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Text(
              _date(creation.createdAt),
              style: const TextStyle(fontSize: 10, color: StudioColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();
  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.broken_image_outlined, color: StudioColors.muted),
        SizedBox(height: 5),
        Text(
          'Image unavailable',
          style: TextStyle(fontSize: 10, color: StudioColors.muted),
        ),
      ],
    ),
  );
}

class _CreationDialog extends StatelessWidget {
  const _CreationDialog({required this.creation});
  final Creation creation;
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: StudioColors.canvas,
    insetPadding: const EdgeInsets.all(22),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 500),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image(
                image: imageProvider(creation.imagePath),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const _MissingImage(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${BoothTemplate.byId(creation.templateId).name}  ·  ${creation.filterName}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            _date(creation.createdAt),
            style: const TextStyle(color: StudioColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'Share',
                onPressed: () async {
                  try {
                    await shareImage(creation.imagePath);
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not share: $error')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.ios_share_rounded),
              ),
              IconButton(
                tooltip: isBrowser ? 'Download image' : 'Save to Photos',
                onPressed: () async {
                  try {
                    await saveImageToDevice(creation.imagePath);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isBrowser
                                ? 'Image download started.'
                                : 'Saved to Photos.',
                          ),
                        ),
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not save: $error')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.download_rounded),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () async {
                  await context.read<StudioState>().deleteCreation(creation);
                  if (context.mounted) Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

String _date(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
