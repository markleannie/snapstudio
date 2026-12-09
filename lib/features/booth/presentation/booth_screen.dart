import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/models/studio_models.dart';
import '../../../core/state/studio_state.dart';
import '../../../core/theme/studio_theme.dart';
import '../../../shared/widgets/studio_shell.dart';

class BoothScreen extends StatelessWidget {
  const BoothScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<StudioState>();
    final template = state.selectedTemplate;
    final columns = MediaQuery.sizeOf(context).width >= 680 ? 3 : 2;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
          children: [
            Text(
              'Your booth,\nyour little rules.',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Choose a frame and a mood. We’ll take it from there.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: StudioColors.muted),
            ),
            const SizedBox(height: 24),
            const SectionHeading('Choose a strip'),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: BoothTemplate.all.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 11,
                mainAxisSpacing: 11,
                childAspectRatio: columns == 2 ? 1.02 : 1.12,
              ),
              itemBuilder: (context, index) {
                final item = BoothTemplate.all[index];
                final active = item.id == state.selectedTemplateId;
                return InkWell(
                  onTap: () => context.read<StudioState>().configure(
                    templateId: item.id,
                    shots: item.frameCount,
                  ),
                  borderRadius: BorderRadius.circular(21),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: active ? StudioColors.blush : StudioColors.white,
                      border: Border.all(
                        color: active ? StudioColors.pink : StudioColors.line,
                        width: active ? 1.6 : 1,
                      ),
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.frameCount} frames',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: StudioColors.muted,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Icon(
                                active
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                color: active
                                    ? StudioColors.pink
                                    : StudioColors.line,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                        _TinyTemplate(template: item),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 23),
            const SectionHeading('Pick a mood'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: StudioFilter.all
                  .take(9)
                  .map(
                    (filter) => _FilterChip(
                      filter: filter,
                      selected: filter.name == state.selectedFilterName,
                      onTap: () => context.read<StudioState>().configure(
                        filterName: filter.name,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),
            const SectionHeading('Little countdown'),
            const SizedBox(height: 10),
            Row(
              children: [3, 5, 10].map((seconds) {
                final active = state.captureTimer == seconds;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () =>
                          context.read<StudioState>().configure(timer: seconds),
                      borderRadius: BorderRadius.circular(15),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? StudioColors.blush
                              : StudioColors.white,
                          border: Border.all(
                            color: active
                                ? StudioColors.rose
                                : StudioColors.line,
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          '${seconds}s',
                          style: TextStyle(
                            color: StudioColors.ink,
                            fontWeight: active
                                ? FontWeight.w900
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 23),
            Row(
              children: [
                const Expanded(child: SectionHeading('Frames per session')),
                DropdownButton<int>(
                  value: state.shotCount,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(14),
                  items: const [2, 3, 4, 6]
                      .map(
                        (number) => DropdownMenuItem(
                          value: number,
                          child: Text('$number shots'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      context.read<StudioState>().configure(shots: value);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            SoftButton(
              label: 'Enter the booth',
              icon: Icons.camera_alt_rounded,
              onPressed: () {
                context.read<StudioState>().beginSession();
                context.go('/capture');
              },
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                '${template.frameCount} little moments  ·  ${state.selectedFilterName}',
                style: const TextStyle(color: StudioColors.muted, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.filter,
    required this.selected,
    required this.onTap,
  });
  final StudioFilter filter;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(24),
    child: Container(
      padding: const EdgeInsets.fromLTRB(9, 7, 12, 7),
      decoration: BoxDecoration(
        color: selected ? StudioColors.blush : Colors.white,
        border: Border.all(
          color: selected ? StudioColors.pink : StudioColors.line,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              color: filter.tone,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            filter.name,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

class _TinyTemplate extends StatelessWidget {
  const _TinyTemplate({required this.template});
  final BoothTemplate template;
  @override
  Widget build(BuildContext context) {
    final frames = List<Widget>.generate(
      template.frameCount.clamp(1, 6),
      (index) => Expanded(
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 2),
          color: [
            StudioColors.pink,
            StudioColors.lilac,
            StudioColors.peach,
          ][index % 3],
        ),
      ),
    );
    return Container(
      width: template.landscape ? 66 : 43,
      height: template.landscape ? 55 : 78,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: template.background,
        border: Border.all(color: StudioColors.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: template.landscape
          ? GridView.count(
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 2,
              mainAxisSpacing: 2,
              children: List.generate(
                template.frameCount.clamp(1, 6),
                (index) => Container(
                  decoration: BoxDecoration(
                    color: [
                      StudioColors.pink,
                      StudioColors.lilac,
                      StudioColors.peach,
                    ][index % 3],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            )
          : Column(children: frames),
    );
  }
}
