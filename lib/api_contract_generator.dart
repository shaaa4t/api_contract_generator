/// Annotation-based code generator for api_contract.
///
/// Use [@ApiContractSchema] to annotate Dart classes, then run
/// `dart run build_runner build` to generate [ApiContract] definitions.
library;

export 'src/annotations/contract_field_annotations.dart';
export 'src/annotations/api_contract_schema.dart';
export 'src/builder/contract_builder.dart' show contractBuilder;
