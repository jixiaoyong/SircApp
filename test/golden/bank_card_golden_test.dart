import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sirc/core/localization/app_locale.dart';
import 'package:sirc/widgets/bank_card_widget.dart';

const _lightPage = Color(0xFFF4F6F8);
const _darkPage = Color(0xFF12161C);

String _findMaterialFontsDir() {
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    final dir = Directory('$envRoot/bin/cache/artifacts/material_fonts');
    if (dir.existsSync()) return dir.path;
  }
  var current = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final candidate = Directory(
      '${current.path}/cache/artifacts/material_fonts',
    );
    if (candidate.existsSync()) return candidate.path;
    current = current.parent;
  }
  throw StateError('无法定位 Flutter SDK material_fonts 目录');
}

Future<void> _loadTestFonts() async {
  final dir = _findMaterialFontsDir();
  Future<ByteData> bytes(String name) async {
    final raw = File('$dir/$name').readAsBytesSync();
    return ByteData.view(Uint8List.fromList(raw).buffer);
  }

  final roboto = FontLoader('Roboto')
    ..addFont(bytes('Roboto-Regular.ttf'))
    ..addFont(bytes('Roboto-Bold.ttf'))
    ..addFont(bytes('Roboto-Italic.ttf'))
    ..addFont(bytes('Roboto-BoldItalic.ttf'));
  await roboto.load();

  final mono = FontLoader('monospace')..addFont(bytes('Roboto-Regular.ttf'));
  await mono.load();
}

void main() {
  late Locale originalLocale;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadTestFonts();
  });

  setUp(() {
    originalLocale = AppLocale.currentLocale;
    AppLocale.setLocale(const Locale('en', 'US'));
  });

  tearDown(() => AppLocale.setLocale(originalLocale));

  Widget host({
    required Brightness brightness,
    required Color pageColor,
    required BankCardWidget card,
  }) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: brightness, fontFamily: 'Roboto'),
      home: Scaffold(
        backgroundColor: pageColor,
        body: Center(
          child: RepaintBoundary(
            key: const ValueKey('golden-surface'),
            child: SizedBox(
              width: 420,
              height: 240,
              child: ColoredBox(
                color: pageColor,
                child: Center(child: card),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('golden: 银行卡浅色主题', (tester) async {
    await tester.pumpWidget(
      host(
        brightness: Brightness.light,
        pageColor: _lightPage,
        card: BankCardWidget(
          bankName: 'Sirc Bank',
          cardNumber: '4929123400003232',
          ownerName: 'ALEX CHEN',
          expirationDate: '08/29',
          cardType: 'Visa',
          width: 380,
          height: 200,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden-surface')),
      matchesGoldenFile('goldens/bank_card_light.png'),
    );
  });

  testWidgets('golden: 银行卡暗色主题', (tester) async {
    await tester.pumpWidget(
      host(
        brightness: Brightness.dark,
        pageColor: _darkPage,
        card: BankCardWidget(
          bankName: 'Sirc Bank',
          cardNumber: '5555123400004444',
          ownerName: 'ALEX CHEN',
          expirationDate: '08/29',
          cardType: 'MasterCard',
          width: 380,
          height: 200,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden-surface')),
      matchesGoldenFile('goldens/bank_card_dark.png'),
    );
  });

  testWidgets('golden: 银行卡选中并打码', (tester) async {
    await tester.pumpWidget(
      host(
        brightness: Brightness.light,
        pageColor: _lightPage,
        card: BankCardWidget(
          bankName: 'Sirc Bank',
          cardNumber: '6222123456789012345',
          ownerName: 'ALEX CHEN',
          expirationDate: '08/29',
          cardType: 'UnionPay',
          width: 380,
          height: 200,
          isSelected: true,
          maskCardNumber: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden-surface')),
      matchesGoldenFile('goldens/bank_card_masked_selected.png'),
    );
  });
}
