import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/studio_state.dart';
import '../../../core/theme/studio_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<StudioState>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
      children: [
        Text(
          'Your studio,\nyour way.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'A few little preferences, saved on this device.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: StudioColors.muted),
        ),
        const SizedBox(height: 24),
        const _GroupTitle('CAPTURE'),
        _SettingCard(
          children: [
            _SettingRow(
              icon: Icons.timer_outlined,
              title: 'Default countdown',
              subtitle: 'Used before each photo',
              trailing: DropdownButton<int>(
                value: state.captureTimer,
                underline: const SizedBox.shrink(),
                items: const [3, 5, 10]
                    .map(
                      (seconds) => DropdownMenuItem(
                        value: seconds,
                        child: Text('${seconds}s'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) state.configure(timer: value);
                },
              ),
            ),
            const _RowDivider(),
            _SettingRow(
              icon: Icons.photo_size_select_actual_outlined,
              title: 'Default number of frames',
              subtitle: 'For a new session',
              trailing: DropdownButton<int>(
                value: state.shotCount,
                underline: const SizedBox.shrink(),
                items: const [2, 3, 4, 6]
                    .map(
                      (number) => DropdownMenuItem(
                        value: number,
                        child: Text('$number'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) state.configure(shots: value);
                },
              ),
            ),
            const _RowDivider(),
            _SettingRow(
              icon: Icons.flip_camera_android_outlined,
              title: 'Start with',
              subtitle: state.preferFrontCamera
                  ? 'Front camera'
                  : 'Rear camera',
              trailing: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Front')),
                  ButtonSegment(value: false, label: Text('Rear')),
                ],
                selected: {state.preferFrontCamera},
                onSelectionChanged: (values) =>
                    state.setCameraPreference(values.first),
              ),
            ),
          ],
        ),
        const SizedBox(height: 21),
        const _GroupTitle('FEEL'),
        _SettingCard(
          children: [
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15),
              secondary: const Icon(
                Icons.music_note_rounded,
                color: StudioColors.pink,
              ),
              title: const Text(
                'Sound effects',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: const Text(
                'Little camera clicks and cues',
                style: TextStyle(fontSize: 11),
              ),
              value: state.soundEffects,
              activeTrackColor: StudioColors.pink,
              onChanged: (value) => state.setPreference('sound', value),
            ),
            const _RowDivider(),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15),
              secondary: const Icon(
                Icons.vibration_rounded,
                color: StudioColors.lilac,
              ),
              title: const Text(
                'Haptic feedback',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: const Text(
                'A gentle tap after each frame',
                style: TextStyle(fontSize: 11),
              ),
              value: state.haptics,
              activeTrackColor: StudioColors.pink,
              onChanged: (value) => state.setPreference('haptics', value),
            ),
            const _RowDivider(),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15),
              secondary: const Icon(
                Icons.photo_outlined,
                color: StudioColors.peach,
              ),
              title: const Text(
                'Keep original frames',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: const Text(
                'Keep uncomposed session photos',
                style: TextStyle(fontSize: 11),
              ),
              value: state.saveOriginals,
              activeTrackColor: StudioColors.pink,
              onChanged: (value) => state.setPreference('originals', value),
            ),
          ],
        ),
        const SizedBox(height: 21),
        const _GroupTitle('EXPORT'),
        _SettingCard(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Export format',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'jpeg', label: Text('JPEG')),
                          ButtonSegment(value: 'png', label: Text('PNG')),
                        ],
                        selected: {state.exportFormat},
                        onSelectionChanged: (selection) =>
                            state.setFormat(selection.first),
                      ),
                    ],
                  ),
                  if (state.exportFormat == 'jpeg') ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(
                          Icons.high_quality_rounded,
                          color: StudioColors.pink,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'JPEG quality',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text('${state.exportQuality}%'),
                      ],
                    ),
                    Slider(
                      value: state.exportQuality.toDouble(),
                      min: 75,
                      max: 100,
                      divisions: 5,
                      onChanged: (value) => state.setQuality(value.round()),
                    ),
                    const Text(
                      'Higher quality makes larger files.',
                      style: TextStyle(color: StudioColors.muted, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 21),
        const _GroupTitle('ON THIS DEVICE'),
        _SettingCard(
          children: [
            ListTile(
              leading: const Icon(
                Icons.storage_rounded,
                color: StudioColors.pink,
              ),
              title: const Text(
                'Saved creations',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text(
                '${state.creations.length} photo strips stored locally',
                style: const TextStyle(fontSize: 11),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _storageDialog(context, state),
            ),
            const _RowDivider(),
            ListTile(
              leading: const Icon(
                Icons.delete_sweep_outlined,
                color: Colors.redAccent,
              ),
              title: const Text(
                'Clear gallery',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: const Text(
                'Permanently delete saved photo strips',
                style: TextStyle(fontSize: 11),
              ),
              onTap: state.creations.isEmpty
                  ? null
                  : () => _confirmClear(context, state),
            ),
          ],
        ),
        const SizedBox(height: 21),
        const _GroupTitle('ABOUT SNAPSTUDIO'),
        _SettingCard(
          children: [
            const ListTile(
              leading: Icon(Icons.camera_rounded, color: StudioColors.pink),
              title: Text(
                'SNAPSTUDIO',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                'A small photo booth, just for you.\nPhotos stay on your device unless you choose to share.',
                style: TextStyle(fontSize: 12, height: 1.5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _confirmClear(BuildContext context, StudioState state) async {
  final clear = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Clear your gallery?'),
      content: const Text(
        'Saved photo strips on this device will be deleted. This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep them'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
          child: const Text('Delete all'),
        ),
      ],
    ),
  );
  if (clear == true) await state.clearGallery();
}

Future<void> _storageDialog(
  BuildContext context,
  StudioState state,
) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Your local gallery'),
    content: Text(
      '${state.creations.length} saved strips\n\nAll files stay in SNAPSTUDIO on this device. You can save a copy to Photos or share it whenever you like.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Got it'),
      ),
    ],
  ),
);

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9, left: 2),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 10,
        letterSpacing: 1.2,
        color: StudioColors.muted,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: StudioColors.line),
    ),
    child: Column(children: children),
  );
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(15, 11, 10, 11),
    child: Row(
      children: [
        Icon(icon, color: StudioColors.pink),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: StudioColors.muted),
              ),
            ],
          ),
        ),
        trailing,
      ],
    ),
  );
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 54, endIndent: 14);
}
