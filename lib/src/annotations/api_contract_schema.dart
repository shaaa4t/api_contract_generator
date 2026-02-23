import 'package:api_contract/api_contract.dart' show ContractMode;

/// Marks a Dart class as an API contract schema definition.
///
/// When processed by `build_runner`, a corresponding [ApiContract]
/// instance will be generated in a `.g.dart` file.
///
/// **Usage with model classes:**
///
/// ```dart
/// @ApiContractSchema(mode: ContractMode.strict, version: '1.0')
/// class Post {
///   final int id;
///   final String title;
///
///   @optional
///   final String? description;
/// }
/// ```
///
/// **Field-level annotations:**
/// - `@optional` - Field is optional (can be missing)
/// - `@nullable` - Field is required but can be null
/// - `@deprecated` - Field is deprecated
class ApiContractSchema {
  /// The contract validation mode.
  ///
  /// Use [ContractMode.strict] to flag unexpected fields,
  /// or [ContractMode.lenient] to ignore them.
  /// Defaults to [ContractMode.lenient].
  final ContractMode mode;

  /// An optional version string for the generated contract.
  final String? version;

  /// An optional model type to extract the contract schema from.
  ///
  /// When provided, the generator will analyze the model class and
  /// automatically extract field definitions, types, and nested models.
  ///
  /// ```dart
  /// @ApiContractSchema(model: PostModel)
  /// class PostsEndpoint {}
  /// ```
  final Type? model;

  /// Creates an [ApiContractSchema] annotation.
  const ApiContractSchema({
    this.mode = ContractMode.lenient,
    this.version,
    this.model,
  });
}
