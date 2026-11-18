import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/di/injection.config.dart';

/// The application service locator.
///
/// Only `main` (through the generated initializer) and widget tests configure
/// this instance. Presentation code may read from it but must never register
/// services.
final GetIt getIt = GetIt.instance;

@InjectableInit(preferRelativeImports: false)
Future<void> configureDependencies() async => getIt.init();
