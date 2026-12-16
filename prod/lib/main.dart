import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'app/services.dart';
import 'app/shell.dart';
import 'design/components.dart';
import 'design/theme.dart';
import 'design/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fonts ship under SIL OFL 1.1; their licences appear in «Лицензии».
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [('Unbounded', 'OFL-Unbounded'), ('Onest', 'OFL-Onest'), ('JetBrains Mono', 'OFL-JetBrainsMono')]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/$file.txt'));
    }
  });
  Intl.defaultLocale = 'ru';
  await initializeDateFormatting('ru');
  Services? services;
  Object? error;
  try {
    services = await Services.bootstrap();
  } catch (e, st) {
    error = e;
    debugPrint('Bootstrap failed: $e\n$st');
  }
  runApp(ProdApp(services: services, error: error));
}

class ProdApp extends StatelessWidget {
  const ProdApp({super.key, this.services, this.error});
  final Services? services;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'PROD',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      darkTheme: buildTheme(),
      themeMode: ThemeMode.dark,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: services == null ? _Fatal(error) : const Shell(),
    );
    return services == null ? app : AppScope(services: services!, child: app);
  }
}

class _Fatal extends StatelessWidget {
  const _Fatal(this.error);
  final Object? error;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SignalBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(S.xl),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('PROD не смог открыть хранилище', style: T.h1),
                  const SizedBox(height: S.md),
                  SelectableText('$error', style: T.bodyDim),
                  const SizedBox(height: S.md),
                  Text('Ваши данные не удалены. Если у вас есть файл .prodbackup, переустановите приложение и импортируйте его.', style: T.small),
                ]),
              ),
            ),
          ),
        ),
      );
}
