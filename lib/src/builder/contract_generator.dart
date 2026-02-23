import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import '../annotations/contract_field_annotations.dart';
import '../annotations/api_contract_schema.dart';

/// Generates [ApiContract] code for classes annotated with
/// [@ApiContractSchema].
class ContractGenerator extends GeneratorForAnnotation<ApiContractSchema> {
  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    if (element is! ClassElement) {
      throw InvalidGenerationSourceError(
        '@ApiContractSchema can only be applied to classes.',
        element: element,
      );
    }

    final className = element.name!;
    final varName = _toVariableName(className);

    // Read mode as enum value
    final modeReader = annotation.peek('mode');
    String modeEnumValue = 'lenient';
    if (modeReader != null && !modeReader.isNull) {
      final indexField = modeReader.objectValue.getField('index');
      if (indexField != null) {
        final index = indexField.toIntValue();
        // ContractMode: strict=0, lenient=1
        modeEnumValue = index == 0 ? 'strict' : 'lenient';
      }
    }

    final version = annotation.peek('version')?.stringValue;
    final modelType = annotation.peek('model')?.typeValue;

    final buffer = StringBuffer();
    buffer.writeln('/// Generated contract for [$className].');
    buffer.write('final $varName = ApiContract(');
    buffer.writeln();

    if (modeEnumValue == 'strict') {
      buffer.writeln('  mode: ContractMode.strict,');
    }
    if (version != null) {
      buffer.writeln("  version: '$version',");
    }

    buffer.writeln('  fields: {');

    // If model parameter is provided, extract fields from the model class
    // Otherwise, use the annotated class fields
    final ClassElement? modelClass = modelType != null && modelType.element is ClassElement
        ? modelType.element as ClassElement
        : null;

    final fieldsToProcess = modelClass?.fields ?? element.fields;

    // Check if this is a model (with simple @optional/@nullable annotations)
    // vs. old-style annotated contract class (with @contractRequired, @nested, etc.)
    final hasComplexFieldAnnotations = fieldsToProcess.any((field) =>
      field.metadata.annotations.any((m) {
        final value = m.computeConstantValue();
        final typeName = value?.type?.getDisplayString() ?? '';
        // Only check for old-style complex annotations, not simple @optional/@nullable
        return typeName.contains('contractRequired') || typeName.contains('Nested') ||
               typeName.contains('ListField');
      })
    );
    final fromModel = modelClass != null || !hasComplexFieldAnnotations;

    for (final field in fieldsToProcess) {
      if (field.isStatic || field.isSynthetic) continue;
      final fieldCode = _generateField(field, fromModel);
      buffer.writeln("    '${field.name}': $fieldCode,");
    }

    buffer.writeln('  },');
    buffer.writeln(');');

    return buffer.toString();
  }

  String _generateField(FieldElement field, [bool fromModel = false]) {
    final metadata = field.metadata.annotations;

    // Check for explicit annotations first, then infer from type
    final hasOptionalAnnotation = _hasAnnotation<ContractOptional>(metadata);
    final hasNullableAnnotation = _hasAnnotation<ContractNullable>(metadata);

    final isOptional = hasOptionalAnnotation ||
        (fromModel && !hasNullableAnnotation && field.type.nullabilitySuffix != NullabilitySuffix.none);
    final isNullable = hasNullableAnnotation;
    final isNested = fromModel
        ? _isCustomClass(field.type)
        : _hasAnnotation<Nested>(metadata);
    final isListField = fromModel
        ? _isListType(field.type)
        : _hasAnnotation<ListField>(metadata);
    final deprecatedAnnotation = _getAnnotation<ContractDeprecated>(metadata);

    if (deprecatedAnnotation != null) {
      final message = deprecatedAnnotation.peek('message')?.stringValue;
      final fieldType = _dartTypeToFieldType(field.type);
      if (message != null) {
        return "ContractField.deprecated(type: FieldType.$fieldType, message: '$message')";
      }
      return 'ContractField.deprecated(type: FieldType.$fieldType)';
    }

    if (isNested) {
      final typeName = field.type.getDisplayString();
      final nestedVar = _toVariableName(typeName);
      if (isOptional) {
        return 'ContractField.nested(nestedContract: $nestedVar, isRequired: false)';
      }
      return 'ContractField.nested(nestedContract: $nestedVar)';
    }

    if (isListField) {
      if (isOptional) {
        return 'ContractField.list(isRequired: false)';
      }
      return 'ContractField.list()';
    }

    final fieldType = _dartTypeToFieldType(field.type);

    if (isOptional) {
      return 'ContractField.optional(type: FieldType.$fieldType)';
    }
    if (isNullable) {
      return 'ContractField.nullable(type: FieldType.$fieldType)';
    }
    return 'ContractField.required(type: FieldType.$fieldType)';
  }

  String _dartTypeToFieldType(DartType type) {
    final name = type.getDisplayString().replaceAll('?', '');
    switch (name) {
      case 'String':
        return 'string';
      case 'int':
      case 'double':
      case 'num':
        return 'number';
      case 'bool':
        return 'boolean';
      case 'List':
        return 'list';
      case 'Map':
        return 'map';
      // Built-in Dart types that serialize to strings in JSON
      case 'DateTime':
      case 'Uri':
      case 'RegExp':
        return 'string';
      // Built-in Dart types that serialize to numbers in JSON
      case 'Duration':
      case 'BigInt':
        return 'number';
      default:
        if (name.startsWith('List')) return 'list';
        if (name.startsWith('Map')) return 'map';
        return 'any';
    }
  }

  bool _hasAnnotation<T>(Iterable<ElementAnnotation> metadata) {
    return metadata.any((m) {
      final value = m.computeConstantValue();
      return value?.type?.getDisplayString() == T.toString();
    });
  }

  ConstantReader? _getAnnotation<T>(Iterable<ElementAnnotation> metadata) {
    for (final m in metadata) {
      final value = m.computeConstantValue();
      if (value?.type?.getDisplayString() == T.toString()) {
        return ConstantReader(value);
      }
    }
    return null;
  }

  /// Converts `"Post"` to `"postContract"` or `"UserContract"` to `"userContract"`.
  /// Also handles nullable types like `"OwnerModel?"` → `"ownerModelContract"`.
  String _toVariableName(String className) {
    if (className.isEmpty) return className;

    // Remove nullable suffix (?) if present
    final cleanName = className.replaceAll('?', '');

    final baseName = cleanName.endsWith('Contract')
        ? cleanName
        : '${cleanName}Contract';
    return baseName[0].toLowerCase() + baseName.substring(1);
  }

  /// Checks if a type is a custom class (not a primitive or collection).
  bool _isCustomClass(DartType type) {
    final name = type.getDisplayString().replaceAll('?', '');
    // Check if it's not a primitive type
    if (['String', 'int', 'double', 'num', 'bool'].contains(name)) {
      return false;
    }
    // Check if it's not a built-in Dart type
    if ([
      'DateTime',
      'Duration',
      'Uri',
      'BigInt',
      'RegExp',
    ].contains(name)) {
      return false;
    }
    // Check if it's not a collection type
    if (name.startsWith('List') || name.startsWith('Map')) {
      return false;
    }
    // It's a custom class
    return type.element is ClassElement;
  }

  /// Checks if a type is a List.
  bool _isListType(DartType type) {
    final name = type.getDisplayString().replaceAll('?', '');
    return name.startsWith('List');
  }
}
