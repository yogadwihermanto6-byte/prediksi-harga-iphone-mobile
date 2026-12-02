import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/prediction_result.dart';
import '../models/vision_result.dart';

class AuthResult {
  final bool success;
  final String message;
  final String username;
  final String namaLengkap;
  final String? fotoProfil;

  const AuthResult({
    required this.success,
    required this.message,
    required this.username,
    required this.namaLengkap,
    this.fotoProfil,
  });

  factory AuthResult.fromJson(dynamic json) {
    return AuthResult(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      namaLengkap: (json['nama_lengkap'] ?? '').toString(),
      fotoProfil: json['foto_profil']?.toString(),
    );
  }
}

class IphoneApi {
  // Gunakan 127.0.0.1:8000 untuk koneksi kabel USB (wajib jalankan 'adb reverse tcp:8000 tcp:8000')
  // atau ganti ke IP Wi-Fi asli laptop dari perintah 'ipconfig' jika tanpa kabel USB.
  static const baseUrl = 'http://127.0.0.1:8000';

  static Future<AuthResult> login({
    required String username,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(_extractError(response));
    }

    return AuthResult.fromJson(jsonDecode(response.body));
  }

  static Future<AuthResult> register({
    required String namaLengkap,
    required String username,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nama_lengkap': namaLengkap,
        'username': username,
        'password': password,
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(_extractError(response));
    }

    return AuthResult.fromJson(jsonDecode(response.body));
  }

  static Future<AuthResult> updateProfile({
    required String username,
    required String namaLengkap,
    String? newPassword,
    String? fotoProfil,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/profile/update'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'nama_lengkap': namaLengkap,
        'new_password': newPassword,
        'foto_profil': fotoProfil,
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception(_extractError(response));
    }

    return AuthResult.fromJson(jsonDecode(response.body));
  }

  static Future<PredictionResult> predict({
    required String model,
    required String seri,
    required String storage,
    required int batteryHealth,
    required String kondisiFisik,
    required String kelengkapan,
    required String statusGaransi,
    required int sisaGaransi,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/predict'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': model,
        'seri': seri,
        'storage': storage,
        'battery_health': batteryHealth,
        'kondisi_fisik': kondisiFisik,
        'kelengkapan': kelengkapan,
        'status_garansi': statusGaransi,
        'sisa_garansi': sisaGaransi,
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Server gagal (${response.statusCode})');
    }

    return PredictionResult.fromJson(jsonDecode(response.body));
  }

  static Future<VisionResult> detectConditionSixSides({
    required List<Uint8List> imageBytesList,
    required List<String> filenames,
  }) async {
    if (imageBytesList.length != 6) {
      throw Exception('Wajib melengkapi tepat 6 foto (Depan, Belakang, Atas, Bawah, Kanan, Kiri).');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/v1/detect-condition'),
    );

    for (int i = 0; i < imageBytesList.length; i++) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'files',
          imageBytesList[i],
          filename: i < filenames.length ? filenames[i] : 'sisi_${i + 1}.jpg',
        ),
      );
    }

    final streamedResponse = await request.send().timeout(const Duration(seconds: 40));
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception(_extractError(response));
    }

    return VisionResult.fromJson(jsonDecode(response.body));
  }

  static Future<BatteryHealthVisionResult> detectBatteryHealth({
    required Uint8List imageBytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/v1/detect-battery-health'),
    );

    request.files.add(
      http.MultipartFile.fromBytes('file', imageBytes, filename: filename),
    );

    final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception(_extractError(response));
    }

    return BatteryHealthVisionResult.fromJson(jsonDecode(response.body));
  }

  static Future<DeviceInfoVisionResult> detectDeviceInfo({
    required Uint8List imageBytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/v1/detect-device-info'),
    );

    request.files.add(
      http.MultipartFile.fromBytes('file', imageBytes, filename: filename),
    );

    final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception(_extractError(response));
    }

    return DeviceInfoVisionResult.fromJson(jsonDecode(response.body));
  }

  static String _extractError(http.Response response) {
    String detail = 'Status ${response.statusCode}';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded['detail'] != null) {
        detail = decoded['detail'].toString();
      }
    } catch (_) {}
    return detail;
  }

  static Future<List> getHistory() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/history'),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'] as List;
    }
    return [];
  }

  static Future<List> getDataset({String? model}) async {
    final uri = model != null
        ? Uri.parse('$baseUrl/api/v1/dataset?model=${Uri.encodeComponent(model)}')
        : Uri.parse('$baseUrl/api/v1/dataset');
    final response = await http.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'] as List;
    }
    return [];
  }
}