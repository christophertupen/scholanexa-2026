/// Pembaca nilai JSON yang toleran terhadap tipe dari backend.
///
/// Backend mengirim angka sebagai `int`, tanggal sebagai string ISO-8601, dan
/// relasi opsional sebagai `null`. Helper di sini menjaga model tetap ringkas.
int? jsonInt(dynamic value) {
  if (value is int) {
    return value;
  }

  if (value is num) {
    return value.toInt();
  }

  if (value is String) {
    return int.tryParse(value);
  }

  return null;
}

String? jsonString(dynamic value) {
  if (value == null) {
    return null;
  }

  if (value is String) {
    return value;
  }

  return value.toString();
}

bool? jsonBool(dynamic value) {
  if (value is bool) {
    return value;
  }

  if (value is num) {
    return value != 0;
  }

  if (value is String) {
    final normalized = value.toLowerCase();

    if (normalized == 'true' || normalized == '1') {
      return true;
    }

    if (normalized == 'false' || normalized == '0') {
      return false;
    }
  }

  return null;
}

DateTime? jsonDateTime(dynamic value) {
  final raw = jsonString(value);

  if (raw == null || raw.isEmpty) {
    return null;
  }

  return DateTime.tryParse(raw);
}

Map<String, dynamic>? jsonMap(dynamic value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }

  return null;
}

List<dynamic> jsonList(dynamic value) {
  if (value is List) {
    return value;
  }

  return const [];
}
