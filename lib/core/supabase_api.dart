import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'config.dart';

class SupabaseApi {
  static String sha256Hex(String input) {
    final bytes = utf8.encode(input.trim());
    return sha256.convert(bytes).toString();
  }

  static Future<dynamic> rpc(String fnName, Map<String, dynamic> body) async {
    final uri = Uri.parse('${AppConfig.supabaseUrl}/rest/v1/rpc/$fnName');
    final res = await http
        .post(
          uri,
          headers: {
            'apikey': AppConfig.supabasePublishableKey,
            'Authorization': 'Bearer ${AppConfig.supabasePublishableKey}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('RPC $fnName HTTP ${res.statusCode}');
    }
    if (res.body.trim().isEmpty) return null;
    return jsonDecode(res.body);
  }

  // Public read RPCs (zero direct app_state SELECT)
  static Future<Map<String, dynamic>> getPublicMeta() async {
    final data = await rpc('get_public_meta', {});
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  static Future<List<Map<String, dynamic>>> searchStudents(String query) async {
    if (query.trim().length < 2) return [];
    final data = await rpc('search_students', {'p_query': query.trim()});
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  // Teacher RPCs
  static Future<String?> verifyTeacherLogin(String password) async {
    final res = await rpc('verify_teacher_login', {'p_password': password});
    if (res is String && res.isNotEmpty) return res;
    if (res is List && res.isNotEmpty) {
      final first = res.first;
      if (first is Map && first['circle_id'] != null) {
        return first['circle_id'].toString();
      }
      return first.toString();
    }
    return null;
  }

  static Future<Map<String, dynamic>?> teacherGetCircle(String password) async {
    final res = await rpc('teacher_get_circle', {'p_password': password});
    if (res is Map) return Map<String, dynamic>.from(res);
    return null;
  }

  static Future<void> teacherSaveCircle({
    required String circleId,
    required String password,
    required Map<String, dynamic> data,
  }) async {
    await rpc('teacher_save_circle', {
      'p_circle_id': circleId,
      'p_password': password,
      'p_data': data,
    });
  }

  // Admin RPCs
  static Future<bool> verifyDirectorPassword(String hash) async {
    final res = await rpc('verify_director_password', {'p_pass_hash': hash});
    return res == true;
  }

  static Future<List<Map<String, dynamic>>> adminGetAllState(
    String hash,
  ) async {
    final res = await rpc('admin_get_all_state', {'p_password_hash': hash});
    if (res is List) {
      return res
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  static Future<void> adminSaveState({
    required String hash,
    required String id,
    required Map<String, dynamic> data,
  }) async {
    await rpc('admin_save_state', {
      'p_pass_hash': hash,
      'p_row_id': id,
      'p_data': data,
    });
  }

  static Future<void> adminDeleteRow({
    required String hash,
    required String id,
  }) async {
    await rpc('admin_delete_row', {'p_pass_hash': hash, 'p_row_id': id});
  }

  static Future<void> setCirclePassword({
    required String hash,
    required String circleId,
    required String newPassword,
  }) async {
    await rpc('set_circle_password', {
      'p_pass_hash': hash,
      'p_circle_id': circleId,
      'p_circle_password': newPassword,
    });
  }

  /// Archives the current month for every student, on the server.
  static Future<void> adminArchiveMonth({
    required String hash,
    required String label,
    required bool reset,
  }) async {
    await rpc('admin_archive_month', {
      'p_pass_hash': hash,
      'p_label': label,
      'p_reset': reset,
    });
  }

  /// Adds archived months from a file. Active records are never touched.
  static Future<Map<String, dynamic>> adminImportArchive({
    required String hash,
    required String label,
    required List<Map<String, dynamic>> records,
  }) async {
    final res = await rpc('admin_import_archive', {
      'p_pass_hash': hash,
      'p_label': label,
      'p_records': records,
    });
    return res is Map ? Map<String, dynamic>.from(res) : {};
  }

  static Future<void> adminRenameArchive({
    required String hash,
    required String oldLabel,
    required String newLabel,
  }) async {
    await rpc('admin_rename_archive', {
      'p_pass_hash': hash,
      'p_old': oldLabel,
      'p_new': newLabel,
    });
  }

  /// Adds or removes points for one student, on the server.
  static Future<Map<String, dynamic>> adminAdjustPoints({
    required String hash,
    required String circleId,
    required String studentId,
    required int delta,
    required String reason,
  }) async {
    final res = await rpc('admin_adjust_points', {
      'p_pass_hash': hash,
      'p_circle_id': circleId,
      'p_student_id': studentId,
      'p_delta': delta,
      'p_reason': reason,
    });
    return res is Map ? Map<String, dynamic>.from(res) : {};
  }

  static Future<void> adminDeleteArchive({
    required String hash,
    required String label,
  }) async {
    await rpc('admin_delete_archive', {'p_pass_hash': hash, 'p_label': label});
  }
}
