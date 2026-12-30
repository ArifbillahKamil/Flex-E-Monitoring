import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flex_e_monitor/core/app.dart';
import 'package:flex_e_monitor/core/router/app_router.dart';
import 'package:flex_e_monitor/features/auth/application/auth_controller.dart';
import 'package:flex_e_monitor/features/fleet/application/fleet_controller.dart';
import 'package:flex_e_monitor/features/map/presentation/map_screen.dart';
import 'package:flex_e_monitor/features/session/application/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final config =
        jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())
            as Map<String, Object?>;
    final sdkRoot = config['flutterRoot']! as String;
    final sdk = Uri.parse('$sdkRoot/');
    final fonts = FontLoader('Roboto');
    for (final weight in ['regular', 'medium', 'bold', 'black']) {
      fonts.addFont(
        File.fromUri(
          sdk.resolve('bin/cache/artifacts/material_fonts/roboto-$weight.ttf'),
        ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    }
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  final captureKey = GlobalKey();

  Future<ProviderContainer> startApp(
    WidgetTester tester, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        demoClockProvider.overrideWithValue(() => DateTime(2026, 11, 9, 9, 41)),
        mapTilesEnabledProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: captureKey,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: const FlexEMonitorApp(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('CAPTURE_PROTOTYPE')) return;
    final boundary =
        captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/prototype/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
    'landing, login gagal, sesi teknisi, kritis dan riwayat melalui UI',
    (tester) async {
      final container = await startApp(tester);
      await capture(tester, '01-welcome');
      await tester.tap(find.text('Mulai sekarang'));
      await tester.pumpAndSettle();
      await capture(tester, '02-login');
      await tester.enterText(find.byType(TextFormField).last, 'salah');
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email atau kata sandi salah'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last, 'flexe123');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Mulai sesi bertugas'), findsOneWidget);
      await tester.tap(find.byType(Checkbox));
      await tester.ensureVisible(find.text('Mulai sesi'));
      await tester.tap(find.text('Mulai sesi'));
      await tester.pumpAndSettle();
      expect(container.read(sessionControllerProvider).isActive, isTrue);
      await tester.drag(find.byType(ListView).first, const Offset(0, 1600));
      await tester.pumpAndSettle();
      await capture(tester, '03-technician');
      await tester.scrollUntilVisible(
        find.text('Simulasikan perjalanan +1 km'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simulasikan perjalanan +1 km'));
      await tester.pumpAndSettle();
      expect(container.read(visibleUnitsProvider).single.vehicle.distanceKm, 1);
      await tester.ensureVisible(find.text('Kritis'));
      await tester.tap(find.text('Kritis'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Energi kritis (simulasi)'), findsOneWidget);
      container.read(appRouterProvider).go('/home');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Akhiri'),
        -400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Akhiri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akhiri sesi'));
      await tester.pumpAndSettle();
      expect(container.read(sessionControllerProvider).isActive, isFalse);
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Riwayat perjalanan'), findsOneWidget);
      expect(find.text('1.0 km'), findsOneWidget);
      await capture(tester, '04-history');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'operator melihat armada, filter kritis, detail, peta, dan pengelolaan',
    (tester) async {
      final container = await startApp(tester);
      await tester.tap(find.text('Mulai sekarang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Operator'));
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar kendaraan'), findsOneWidget);
      await capture(tester, '05-fleet');
      await tester.tap(find.text('Uji sensor Elektro'));
      await tester.pumpAndSettle();
      expect(find.text('Sumber: data contoh'), findsOneWidget);
      expect(find.text('Panel surya'), findsOneWidget);
      expect(find.text('Baterai'), findsOneWidget);
      expect(find.text('84,02 V'), findsOneWidget);
      expect(find.text('13,49 V'), findsOneWidget);
      expect(find.text('41 Wh'), findsOneWidget);
      expect(find.text('14 Wh'), findsOneWidget);
      await capture(tester, '08-solar-sensor-test');
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Energi kritis, 1 kendaraan'));
      await tester.pumpAndSettle();
      expect(find.text('1 dari 4 kendaraan'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  FLEXE-01  ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('Unit tidak ditemukan'), findsOneWidget);
      await tester.tap(find.text('Reset filter'));
      await tester.pumpAndSettle();
      expect(find.text('4 dari 4 kendaraan'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  FLEXE-02  ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('1 dari 4 kendaraan'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Flex-E 02'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Flex-E 02'));
      await tester.pumpAndSettle();
      expect(find.text('Detail kendaraan'), findsOneWidget);
      expect(find.text('Sisa baterai'), findsOneWidget);
      expect(find.text('Lihat pada peta'), findsOneWidget);
      await capture(tester, '06-unit-detail');
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar kendaraan'), findsOneWidget);
      await tester.tap(find.text('Peta'));
      await tester.pumpAndSettle();
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      await capture(tester, '07-map');
      container.read(appRouterProvider).go('/management');
      await tester.pumpAndSettle();
      expect(find.text('Pengelolaan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('teknisi dibatasi dari armada dan unit teknisi lain', (
    tester,
  ) async {
    final container = await startApp(tester, textScale: 1.4);
    await container
        .read(authControllerProvider.notifier)
        .login('teknisi@flexe.demo', 'flexe123');
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/fleet');
    await tester.pumpAndSettle();
    expect(find.text('Mulai sesi bertugas'), findsOneWidget);
    container.read(appRouterProvider).go('/sensor-test');
    await tester.pumpAndSettle();
    expect(find.text('Mulai sesi bertugas'), findsOneWidget);
    expect(find.text('Uji sensor Elektro'), findsNothing);
    container.read(appRouterProvider).go('/unit/flexe-02');
    await tester.pumpAndSettle();
    expect(find.text('Unit tidak tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
