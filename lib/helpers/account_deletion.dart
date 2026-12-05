import 'package:dio/dio.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:flutter/foundation.dart';

/// What the server said about a delete-account request.
class AccountDeletionResult {
  final bool deleted;

  /// The server's own message, if it sent one.
  final String? message;

  const AccountDeletionResult(this.deleted, this.message);
}

/// Deletes the signed-in account on the AyurEze server
/// (`GET delete-account`, the same endpoint the patient app uses).
class AccountDeletion {
  AccountDeletion._();

  /// Replaceable in tests.
  @visibleForTesting
  static Future<Response<dynamic>> Function(Dio dio) send =
      (dio) => dio.get(Apis.delete_account);

  /// Never throws: a failed request comes back as not deleted, with the
  /// server's message when there is one.
  static Future<AccountDeletionResult> run(Dio dio) async {
    try {
      final response = await send(dio);
      return parse(response.data);
    } on DioException catch (e) {
      final message = _message(e.response?.data);
      return AccountDeletionResult(false, message);
    } catch (_) {
      return const AccountDeletionResult(false, null);
    }
  }

  /// `{"success": true, "message": "..."}` (or `msg`); success may be
  /// `true`, `1` or `"1"`.
  @visibleForTesting
  static AccountDeletionResult parse(dynamic data) {
    if (data is! Map) return const AccountDeletionResult(false, null);
    final success = data['success'];
    final deleted = success == true || success == 1 || success == '1';
    return AccountDeletionResult(deleted, _message(data));
  }

  static String? _message(dynamic data) {
    if (data is! Map) return null;
    final text = (data['message'] ?? data['msg'])?.toString().trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}
