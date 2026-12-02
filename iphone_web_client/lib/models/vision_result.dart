class VisionResult {
  final String kondisiFisik;
  final double confidence;
  final String metode;
  final String catatan;

  const VisionResult({
    required this.kondisiFisik,
    required this.confidence,
    required this.metode,
    required this.catatan,
  });

  factory VisionResult.fromJson(Map<String, dynamic> json) {
    return VisionResult(
      kondisiFisik: (json['kondisi_fisik'] ?? 'Bagus').toString(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 85.0,
      metode: (json['metode'] ?? 'AI Vision').toString(),
      catatan: (json['catatan'] ?? '').toString(),
    );
  }
}

class BatteryHealthVisionResult {
  final int? batteryHealth;
  final double confidence;
  final String metode;
  final String catatan;

  const BatteryHealthVisionResult({
    required this.batteryHealth,
    required this.confidence,
    required this.metode,
    required this.catatan,
  });

  factory BatteryHealthVisionResult.fromJson(Map<String, dynamic> json) {
    return BatteryHealthVisionResult(
      batteryHealth: (json['battery_health'] as num?)?.toInt(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      metode: (json['metode'] ?? 'AI OCR').toString(),
      catatan: (json['catatan'] ?? '').toString(),
    );
  }
}

class DeviceInfoVisionResult {
  final String? seri;
  final String? model;
  final double confidence;
  final String metode;
  final String catatan;

  const DeviceInfoVisionResult({
    required this.seri,
    required this.model,
    required this.confidence,
    required this.metode,
    required this.catatan,
  });

  factory DeviceInfoVisionResult.fromJson(Map<String, dynamic> json) {
    return DeviceInfoVisionResult(
      seri: json['seri']?.toString(),
      model: json['model']?.toString(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      metode: (json['metode'] ?? 'AI OCR').toString(),
      catatan: (json['catatan'] ?? '').toString(),
    );
  }
}