import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/dictionary_entry.dart';

/// Thời gian chờ tối đa khi gọi Free Dictionary API (8 giây).
const Duration dictionaryLookupTimeout = Duration(seconds: 8);

/// Nguồn ghi vào cột `words.source` khi thẻ lấy được dữ liệu từ Free Dictionary API.
const String freeDictionarySource = 'Free Dictionary API';

/// `error` = không liên lạc được; `serverError` = từ điển có trả lời nhưng báo lỗi.
enum DictionaryLookupStatus { found, notFound, error, serverError }

class DictionaryLookupResult {
  const DictionaryLookupResult({required this.status, this.entry});

  const DictionaryLookupResult.found(DictionaryEntry this.entry) : status = DictionaryLookupStatus.found;
  const DictionaryLookupResult.notFound()
      : status = DictionaryLookupStatus.notFound,
        entry = null;
  const DictionaryLookupResult.error()
      : status = DictionaryLookupStatus.error,
        entry = null;
  const DictionaryLookupResult.serverError()
      : status = DictionaryLookupStatus.serverError,
        entry = null;

  final DictionaryLookupStatus status;
  final DictionaryEntry? entry;
}

class DictionaryRepository {
  DictionaryRepository(this._dio);

  final Dio _dio;

  Future<DictionaryLookupResult> lookup(String term) async {
    final String cleaned = term.trim().toLowerCase();
    if (cleaned.isEmpty) {
      return const DictionaryLookupResult.notFound();
    }

    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        'https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(cleaned)}',
        options: Options(
          receiveTimeout: dictionaryLookupTimeout,
          sendTimeout: dictionaryLookupTimeout,
          validateStatus: (int? status) => status != null && (status == 200 || status == 404),
        ),
      );
      if (response.statusCode == 404) {
        return const DictionaryLookupResult.notFound();
      }
      final DictionaryEntry? entry = parseDictionaryResponse(response.data);
      if (entry == null) {
        return const DictionaryLookupResult.notFound();
      }
      return DictionaryLookupResult.found(entry);
    } on DioException catch (error) {
      // Có response nghĩa là đã tới được máy chủ từ điển, chỉ là nó trả về mã lỗi (vd 500, 429).
      return error.response == null
          ? const DictionaryLookupResult.error()
          : const DictionaryLookupResult.serverError();
    } catch (_) {
      return const DictionaryLookupResult.error();
    }
  }
}

final Provider<Dio> dictionaryDioProvider = Provider<Dio>((ref) {
  final Dio dio = Dio(
    BaseOptions(
      connectTimeout: dictionaryLookupTimeout,
      receiveTimeout: dictionaryLookupTimeout,
      sendTimeout: dictionaryLookupTimeout,
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

final Provider<DictionaryRepository> dictionaryRepositoryProvider = Provider<DictionaryRepository>(
  (ref) => DictionaryRepository(ref.watch(dictionaryDioProvider)),
);
