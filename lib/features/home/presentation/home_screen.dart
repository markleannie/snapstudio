import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/models/studio_models.dart';
import '../../../core/platform/media_storage.dart';
import '../../../core/state/studio_state.dart';
import '../../../core/theme/studio_theme.dart';
import '../../../shared/widgets/studio_mark.dart';
import '../../../shared/widgets/studio_shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<StudioState>();
    final creations = state.creations;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          children: [
            Row(
              children: [
                const _EntranceMark(),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SNAPSTUDIO',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1,
                          fontSize: 14,
                          color: StudioColors.ink,
                        ),
                      ),
                      Text(
                        'your little photo booth',
                        style: TextStyle(
                          fontSize: 11,
                          color: StudioColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Studio settings',
                  onPressed: () => context.go('/settings'),
                  icon: const Icon(
                    Icons.tune_rounded,
                    color: StudioColors.cocoa,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const Text(
              'A LITTLE STUDIO FOR YOU',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 1.45,
                fontWeight: FontWeight.w900,
                color: StudioColors.cocoa,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Let’s make\nmemories!',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 5),
            Text(
              'A tiny photo booth for the people and moments you love.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: StudioColors.muted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 19),
            _HeroCard(onStart: () => context.go('/booth')),
            const SizedBox(height: 24),
            SectionHeading(
              'pick your mood ♡',
              trailing: TextButton(
                onPressed: () => context.go('/booth'),
                child: const Text('all filters'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 116,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: StudioFilter.all.take(7).length,
                separatorBuilder: (_, _) => const SizedBox(width: 11),
                itemBuilder: (context, index) {
                  final filter = StudioFilter.all[index];
                  return _MoodPreview(
                    filter: filter,
                    selected: filter.name == state.selectedFilterName,
                    onTap: () => context.read<StudioState>().configure(
                      filterName: filter.name,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 19),
            SectionHeading(
              'choose your frame',
              trailing: TextButton(
                onPressed: () => context.go('/booth'),
                child: const Text('see all'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 164,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: BoothTemplate.all.take(5).length,
                separatorBuilder: (_, _) => const SizedBox(width: 11),
                itemBuilder: (context, index) {
                  final template = BoothTemplate.all[index];
                  return _TemplateCard(
                    template: template,
                    onTap: () {
                      context.read<StudioState>().configure(
                        templateId: template.id,
                        shots: template.frameCount,
                      );
                      context.go('/booth');
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            SectionHeading(
              'today’s memories',
              trailing: TextButton(
                onPressed: () => context.go('/gallery'),
                child: const Text('open journal'),
              ),
            ),
            const SizedBox(height: 10),
            if (creations.isEmpty)
              const _EmptyRecent()
            else
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: creations.take(6).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 11),
                  itemBuilder: (context, index) {
                    final creation = creations[index];
                    return Container(
                      width: 112,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: StudioColors.white,
                        border: Border.all(color: StudioColors.line),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image(
                          image: imageProvider(creation.imagePath),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: StudioColors.blush,
                            child: Center(
                              child: Icon(
                                Icons.photo_outlined,
                                color: StudioColors.cocoa,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'little moments, kept close ♡',
                style: const TextStyle(
                  fontFamily: 'Caveat',
                  fontSize: 19,
                  color: StudioColors.cocoa,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntranceMark extends StatelessWidget {
  const _EntranceMark();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .82, end: 1),
    duration: const Duration(milliseconds: 420),
    curve: Curves.easeOutBack,
    builder: (context, scale, child) =>
        Transform.scale(scale: scale, child: child),
    child: const StudioMark(size: 44),
  );
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
    decoration: BoxDecoration(
      color: StudioColors.blush,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: StudioColors.white.withValues(alpha: .88)),
    ),
    child: Stack(
      children: [
        const Positioned(
          right: 3,
          top: 0,
          child: Icon(Icons.auto_awesome_rounded, color: StudioColors.white),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: StudioColors.cream,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                '♡  YOUR BOOTH IS READY',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: .85,
                  fontWeight: FontWeight.w900,
                  color: StudioColors.cocoa,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    'Make it a\nphoto-strip day.',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(width: 5),
                const _StripIllustration(),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              'Your look, your people, your little keepsake.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: StudioColors.cocoa,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            SoftButton(
              label: 'Start photobooth',
              icon: Icons.camera_alt_rounded,
              onPressed: onStart,
            ),
          ],
        ),
      ],
    ),
  );
}

class _StripIllustration extends StatelessWidget {
  const _StripIllustration();

  @override
  Widget build(BuildContext context) {
    const colors = [
      StudioColors.peach,
      StudioColors.lavender,
      StudioColors.mint,
      StudioColors.butter,
    ];
    return Transform.rotate(
      angle: .07,
      child: Container(
        width: 68,
        height: 126,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: StudioColors.cream,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F6B5556),
              blurRadius: 12,
              offset: Offset(2, 5),
            ),
          ],
        ),
        child: Column(
          children: List.generate(
            4,
            (index) => Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 3),
                decoration: BoxDecoration(
                  color: colors[index],
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Icon(
                  index.isEven
                      ? Icons.favorite_rounded
                      : Icons.auto_awesome_rounded,
                  size: 12,
                  color: StudioColors.cocoa.withValues(alpha: .52),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoodPreview extends StatelessWidget {
  const _MoodPreview({
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final StudioFilter filter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${filter.name} filter',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 76,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: selected ? StudioColors.blush : Colors.transparent,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected ? StudioColors.rose : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: filter.tone,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.face_3_rounded,
                      size: 39,
                      color: StudioColors.cocoa.withValues(alpha: .58),
                    ),
                    Positioned(
                      right: 5,
                      top: 4,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 12,
                        color: StudioColors.white.withValues(alpha: .94),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              filter.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected ? StudioColors.cocoa : StudioColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template, required this.onTap});
  final BoothTemplate template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${template.name}, ${template.frameCount} frames',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 132,
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
        decoration: BoxDecoration(
          color: StudioColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: StudioColors.line),
        ),
        child: Column(
          children: [
            Expanded(
              child: Center(child: _TemplateArtwork(template: template)),
            ),
            const SizedBox(height: 5),
            Text(
              template.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: StudioColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              template.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9, color: StudioColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TemplateArtwork extends StatelessWidget {
  const _TemplateArtwork({required this.template});
  final BoothTemplate template;

  @override
  Widget build(BuildContext context) {
    const colors = [
      StudioColors.peach,
      StudioColors.lavender,
      StudioColors.pink,
      StudioColors.mint,
      StudioColors.butter,
      StudioColors.blush,
    ];
    final count = template.frameCount.clamp(1, 6);
    final strip = Container(
      width: template.landscape ? 72 : 48,
      height: template.landscape ? 52 : 77,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: template.background,
        border: Border.all(color: StudioColors.line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: template.landscape
          ? GridView.count(
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
              children: List.generate(
                count,
                (index) => Container(
                  decoration: BoxDecoration(
                    color: colors[index % colors.length],
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    size: 10,
                    color: StudioColors.white,
                  ),
                ),
              ),
            )
          : Column(
              children: List.generate(
                count,
                (index) => Expanded(
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: BoxDecoration(
                      color: colors[index % colors.length],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
    );
    return Transform.rotate(angle: -.035, child: strip);
  }
}

class _EmptyRecent extends StatelessWidget {
  const _EmptyRecent();

  @override
  Widget build(BuildContext context) => Container(
    height: 93,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: StudioColors.lavender.withValues(alpha: .43),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: StudioColors.white, width: 1.5),
    ),
    child: const Row(
      children: [
        StudioMark(size: 60, simplified: true),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Your little memories will live here ♡',
                style: TextStyle(
                  color: StudioColors.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Take a photo and start your journal.',
                style: TextStyle(color: StudioColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
