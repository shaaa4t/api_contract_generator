import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'contract_generator.dart';

/// Creates the builder for `build_runner` to use.
///
/// This is referenced from `build.yaml` and called automatically
/// when running `dart run build_runner build`.
Builder contractBuilder(BuilderOptions options) =>
    SharedPartBuilder([ContractGenerator()], 'contract');
