/// Marks a field as required in the generated contract.
///
/// This is the default behavior — fields are required unless
/// annotated with [@optional] or [@nullable].
const contractRequired = ContractRequired();

/// Annotation class for required fields.
class ContractRequired {
  const ContractRequired();
}

/// Marks a field as optional in the generated contract.
///
/// Optional fields do not cause violations when missing from the response.
///
/// ```dart
/// @ApiContractSchema()
/// class User {
///   final String name;  // required by default
///
///   @optional
///   final int? age;     // optional - can be missing
/// }
/// ```
const optional = ContractOptional();
const contractOptional = ContractOptional();

/// Annotation class for optional fields.
class ContractOptional {
  const ContractOptional();
}

/// Marks a field as nullable in the generated contract.
///
/// Nullable fields can have a `null` value without causing a violation.
///
/// ```dart
/// @ApiContractSchema()
/// class User {
///   final String name;  // required, non-null
///
///   @nullable
///   final String? bio;  // required but can be null
/// }
/// ```
const nullable = ContractNullable();
const contractNullable = ContractNullable();

/// Annotation class for nullable fields.
class ContractNullable {
  const ContractNullable();
}

/// Marks a field as a nested object whose type is another
/// [@HttpContractSchema]-annotated class.
const nested = Nested();

/// Annotation class for nested object fields.
class Nested {
  const Nested();
}

/// Marks a field as a list, optionally specifying the item type.
class ListField {
  /// The type of items in the list, if they are
  /// [@HttpContractSchema]-annotated classes.
  final Type? itemType;

  /// Creates a [ListField] annotation.
  const ListField({this.itemType});
}

/// Shorthand for `@ListField()`.
const listField = ListField();

/// Marks a field as deprecated in the generated contract.
class ContractDeprecated {
  /// An optional message explaining why the field is deprecated.
  final String? message;

  /// Creates a [ContractDeprecated] annotation.
  const ContractDeprecated({this.message});
}
