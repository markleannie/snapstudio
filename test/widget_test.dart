import 'dart:ffi';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/open.dart' show OperatingSystem, open;

import 'package:snapstudio/app/app.dart';
import 'package:snapstudio/core/data/app_database.dart';
import 'package:snapstudio/core/models/studio_models.dart';
import 'package:snapstudio/core/state/studio_state.dart';
import 'package:snapstudio/features/booth/presentation/capture_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }

  testWidgets('App renders home screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final database = AppDatabase.forTesting();
    addTearDown(database.close);
    final state = StudioState(database);
    await state.load();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const SnapStudioApp()),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('SNAPSTUDIO'), findsOneWidget);
  });

  testWidgets('Frame review retake and close controls respond', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const ui.Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final database = AppDatabase.forTesting();
    addTearDown(database.close);
    final state = StudioState(database);
    await state.load();
    state.shotCount = 2;
    state.sessionFrames = List.generate(
      2,
      (index) => CaptureFrame(
        path: '/tmp/frame-$index.jpg',
        createdAt: DateTime.now().add(Duration(seconds: index)),
      ),
    );
    expect(state.shotCount, 2);
    expect(state.sessionFrames, hasLength(2));

    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('Home')),
        GoRoute(path: '/capture', builder: (_, _) => const CaptureScreen()),
        GoRoute(path: '/booth', builder: (_, _) => const Text('Booth setup')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    router.go('/capture');
    await tester.pumpAndSettle();

    expect(state.sessionFrames, hasLength(2));
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('Look at those memories.'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Let’s try frame 2 again'), findsOneWidget);

    await tester.tap(find.byTooltip('Close booth'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/booth');
    expect(find.text('Booth setup'), findsOneWidget);
  });
}
