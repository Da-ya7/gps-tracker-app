import '../../../core/errors/api_exception.dart';

class AssignedVehicle {
  const AssignedVehicle({
    required this.id,
    required this.code,
    required this.plate,
  });

  final int id;
  final String code;
  final String plate;

  factory AssignedVehicle.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final id = json['id'];
    final code = json['code'];
    final plate = json['plate'];
    if (id is! int ||
        id <= 0 ||
        code is! String ||
        code.isEmpty ||
        plate is! String ||
        plate.isEmpty) {
      throw ApiException.unexpectedResponse();
    }

    return AssignedVehicle(id: id, code: code, plate: plate);
  }
}
