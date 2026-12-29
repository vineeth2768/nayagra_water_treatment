import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nayagra_water_treatment/app.dart';
import 'package:nayagra_water_treatment/core/constants/app_constants.dart';
import 'package:nayagra_water_treatment/models/customer_model.dart';
import 'package:nayagra_water_treatment/models/service_model.dart';
import 'package:nayagra_water_treatment/models/technician_model.dart';
import 'package:nayagra_water_treatment/models/user_model.dart';
import 'package:nayagra_water_treatment/repositories/auth_repository.dart';
import 'package:nayagra_water_treatment/repositories/customer_repository.dart';
import 'package:nayagra_water_treatment/repositories/dashboard_repository.dart';
import 'package:nayagra_water_treatment/repositories/service_repository.dart';
import 'package:nayagra_water_treatment/repositories/technician_repository.dart';

/// Renders every screen at phone, tablet and desktop sizes with in-memory data
/// and fails on RenderFlex overflows or content that needs sideways scrolling.
///
/// To also save screenshots:
///   flutter test test/responsive --dart-define=SHOT_DIR=some/folder
const _shotDir = String.fromEnvironment('SHOT_DIR');

final _now = DateTime.now();

final _customers = List.generate(12, (i) {
  const names = ['Anand Krishnan Namboothiripad', 'Lakeshore Residency Apartments Association', 'Joseph Mathew', 'Fathima Beevi'];
  const sites = ['Vembanad Backwater Resort & Convention Centre', 'Main Block', 'Vaikom House', 'Unit 4'];
  const cities = ['Thiruvananthapuram', 'Kottayam', 'Vaikom', 'Kochi'];
  return CustomerModel(
    id: 'c$i',
    name: names[i % 4],
    phoneNumber: '+91 98765 4321${i % 10}',
    siteName: sites[i % 4],
    city: cities[i % 4],
    state: 'Kerala',
    fullAddress: 'Udayanapuram, near the temple junction, Vaikom Road',
    installationDate: DateTime(_now.year - 1, 3, 10 + i),
    plantType: AppConstants.plantTypes[i % AppConstants.plantTypes.length],
    createdAt: _now.subtract(Duration(days: i)),
    updatedAt: _now,
    nextServiceDate: _now.add(Duration(days: i * 25 - 40)),
    totalServicesCompleted: i % 3,
    customerNotes: 'Raw water TDS 850 ppm. Check the antiscalant dosing on each visit.',
    products: const [CustomerProduct(name: 'Membrane housing 4040 stainless steel', details: 'Two in series')],
    assignedTechnicianName: 'Radhakrishnan Pillai',
  );
});

final _services = [
  for (var i = 0; i < 12; i++) ...[
    _service(i, 1, completed: true, date: _now.subtract(Duration(days: 2 + i))),
    _service(i, 2, completed: false, date: _now.add(Duration(days: i * 25 - 40))),
  ],
];

ServiceModel _service(int i, int number, {required bool completed, required DateTime date}) {
  final c = _customers[i];
  return ServiceModel(
    id: 's$i-$number',
    customerId: c.id,
    customerName: c.name,
    customerPhone: c.phoneNumber,
    siteName: c.siteName,
    city: c.city,
    plantType: c.plantType,
    serviceNumber: number,
    serviceDate: date,
    completedDate: completed ? date : null,
    status: completed ? AppConstants.statusCompleted : AppConstants.statusUpcoming,
    technicianName: completed ? 'Radhakrishnan Pillai' : null,
    serviceNotes: completed ? 'Flushed the membranes, replaced the sediment filter and recalibrated the TDS meter.' : null,
    changesMade: completed ? '5 micron cartridge, carbon block, O-ring kit' : null,
    nextServiceDate: completed ? date.add(const Duration(days: 180)) : null,
    createdAt: _now,
    updatedAt: _now,
  );
}

class _FakeAuth extends Fake implements AuthRepository {
  _FakeAuth(this.currentUser);
  @override
  final UserModel? currentUser;
  @override
  bool get isAuthenticated => currentUser != null;
  @override
  Stream<UserModel?> get authStateChanges => const Stream.empty();
}

class _FakeCustomers extends Fake implements CustomerRepository {
  @override
  Stream<List<CustomerModel>> getCustomersStream() => Stream.value(List.of(_customers));
  @override
  Future<List<CustomerModel>> getCustomers() async => List.of(_customers);
}

class _FakeServices extends Fake implements ServiceRepository {
  @override
  Stream<List<ServiceModel>> getServicesStream() => Stream.value(List.of(_services));
  @override
  Future<List<ServiceModel>> getServices() async => List.of(_services);
}

class _FakeTechnicians extends Fake implements TechnicianRepository {
  final _list = [
    for (final name in ['Radhakrishnan Pillai', 'Sunil', 'Muhammed Shafeeq Abdulrahiman'])
      TechnicianModel(id: name, name: name, phoneNumber: '+91 98470 12345', email: 'technician.with.long.address@example.com', createdAt: _now),
  ];
  @override
  Stream<List<TechnicianModel>> getTechniciansStream() => Stream.value(List.of(_list));
  @override
  Future<List<TechnicianModel>> getTechnicians() async => List.of(_list);
}

Future<void> _loadFonts() async {
  final dir = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String f) async => ByteData.sublistView(await File('$dir/$f').readAsBytes());
  for (final family in ['Segoe UI', 'Roboto', 'FlutterTest', 'Ahem']) {
    final loader = FontLoader(family);
    for (final f in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']) {
      loader.addFont(read(f));
    }
    await loader.load();
  }
  await (FontLoader('MaterialIcons')..addFont(read('materialicons-regular.otf'))).load();
}

const _sizes = <String, Size>{
  '320': Size(320, 640),
  '360': Size(360, 740),
  '390': Size(390, 844),
  '600': Size(600, 960),
  '768': Size(768, 1024),
  '844x390': Size(844, 390),
  '900': Size(900, 700),
  '1024': Size(1024, 768),
  '1280': Size(1280, 800),
  '1440': Size(1440, 900),
  '1920': Size(1920, 1080),
};

typedef _Step = Future<void> Function(WidgetTester tester);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

final _screens = <String, (String, _Step?)>{
  'login': ('/login', null),
  'dashboard': ('/dashboard', null),
  'customers': ('/customers', null),
  'customer_add': ('/customers/add', null),
  'customer_edit': ('/customers/c0/edit', null),
  'customer_details': ('/customers/c0', null),
  'customer_timeline': ('/customers/c0', (t) => _tap(t, find.byType(Tab).at(1))),
  'customer_notes': ('/customers/c0', (t) => _tap(t, find.byType(Tab).at(2))),
  'upcoming': ('/services/upcoming', null),
  'upcoming_complete_dialog': ('/services/upcoming', (t) => _tap(t, find.text('Complete'))),
  'upcoming_reschedule_dialog': ('/services/upcoming', (t) => _tap(t, find.byTooltip('Reschedule Service'))),
  'upcoming_delete_dialog': ('/services/upcoming', (t) => _tap(t, find.byTooltip('Delete Service'))),
  'completed': ('/services/completed', null),
  'completed_report_dialog': ('/services/completed', (t) => _tap(t, find.byTooltip('View Full Service Report'))),
  'history': ('/services/history', null),
  'technicians': ('/technicians', null),
  'technician_dialog': ('/technicians', (t) => _tap(t, find.byIcon(Icons.edit_outlined))),
  'settings': ('/settings', null),
};

/// Checks [screens] at every size. Split over several test files so they run in parallel.
void testScreens(List<String> screens) {
  setUpAll(_loadFonts);

  Future<void> check(WidgetTester tester, String screen, String sizeName, Size size, {double textScale = 1}) async {
    final (route, step) = _screens[screen]!;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final problems = <String>[];
    final oldHandler = FlutterError.onError;
    FlutterError.onError = (d) {
      final where = RegExp(r'[\w/]+\.dart:\d+').allMatches(d.toString()).map((m) => m[0]!).where((s) => s.contains('lib/') || s.contains('views/') || s.contains('widgets/'));
      problems.add('${d.exceptionAsString().split('\n').first} @ ${where.isEmpty ? '?' : where.first}');
    };

    try {
      final customers = _FakeCustomers();
      final services = _FakeServices();
      final boundary = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: boundary,
        child: NayagraCrmApp(
          authRepository: _FakeAuth(route == '/login' ? null : AuthRepository.defaultAdminUser),
          customerRepository: customers,
          serviceRepository: services,
          technicianRepository: _FakeTechnicians(),
          dashboardRepository: DashboardRepository(customerRepository: customers, serviceRepository: services),
        ),
      ));
      await tester.pumpAndSettle();
      if (route != '/login' && route != '/dashboard') {
        // The edit form reads its customer once, so the list has to be loaded first.
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/customers');
        await tester.pumpAndSettle();
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
        await tester.pumpAndSettle();
      }
      await step?.call(tester);

      for (final s in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
        final inTextField = s.context.findAncestorWidgetOfExactType<EditableText>() != null;
        final isTabPager = s.context.findAncestorWidgetOfExactType<TabBarView>() != null;
        if (s.position.axis == Axis.horizontal && !inTextField && !isTabPager && s.position.maxScrollExtent > 0.5) {
          problems.add('needs ${s.position.maxScrollExtent.round()}px of sideways scrolling');
        }
      }

      if (_shotDir.isNotEmpty) {
        await tester.runAsync(() async {
          for (final e in find.byType(Image, skipOffstage: false).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await render.toImage();
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final suffix = textScale == 1 ? '' : '_text$textScale';
          File('$_shotDir/${screen}_$sizeName$suffix.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
    } finally {
      FlutterError.onError = oldHandler;
    }
    expect(problems.toSet(), isEmpty);
  }

  for (final screen in screens) {
    group(screen, () {
      for (final MapEntry(key: name, value: size) in _sizes.entries) {
        testWidgets('fits $name', (tester) => check(tester, screen, name, size));
      }
      testWidgets('fits 390 with 1.5x text', (tester) => check(tester, screen, '390', _sizes['390']!, textScale: 1.5));
    });
  }
}
