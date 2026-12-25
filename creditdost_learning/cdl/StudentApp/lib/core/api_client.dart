import 'dart:io' show Platform;

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';

import 'web_credentials_stub.dart' if (dart.library.js_interop) 'web_credentials_web.dart';

/// Base URL of the student API (production, the same domain and API as the admin app). Paths in
/// PortalRepository are relative to it. Override for local development with
/// --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8080/api (the local backend serves the same routes under /api).
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://learning.creditsaar.com/api',
);

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Thin wrapper over Dio. The backend accepts the student token two ways: an HTTP-only cookie
/// (web) or an `Authorization: Bearer` header (the Android app). The app sends the bearer token
/// returned by sign-in on every request, and the cookie jar is kept for the web build.
class ApiClient {
  ApiClient._(this._dio, this._jar);

  final Dio _dio;
  final CookieJar _jar;

  /// Bearer token from the last successful sign-in. Null when signed out.
  String? token;

  void setToken(String value) => token = value;

  void clearToken() => token = null;

  static Future<ApiClient> create({String baseUrl = apiBaseUrl}) async {
    // Paths start with '/', so the base must not end with one.
    baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');
    // path_provider has no web implementation, and the browser keeps its own cookies,
    // so the web build uses an in-memory jar and skips the cookie interceptor.
    final jar = kIsWeb
        ? CookieJar()
        : PersistCookieJar(
            storage: FileStorage(
              '${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}cookies',
            ),
          );
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Accept': 'application/json'},
      ),
    );
    if (kIsWeb) {
      configureWebCredentials(dio);
    } else {
      dio.interceptors.add(CookieManager(jar));
    }
    return ApiClient.withDio(dio, jar: jar);
  }

  /// Builds a client around [dio]. Used by [create], and by tests that pass a fake HTTP adapter.
  factory ApiClient.withDio(Dio dio, {CookieJar? jar}) {
    final client = ApiClient._(dio, jar ?? CookieJar());
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final t = client.token;
      if (t != null) options.headers['Authorization'] = 'Bearer $t';
      handler.next(options);
    }));
    return client;
  }

  /// Sends a request and returns the decoded JSON body. Throws [ApiException] with the server's
  /// `{"error": "..."}` message when the status is not 2xx.
  Future<dynamic> send(String method, String path, {Object? body}) async {
    try {
      final res = await _dio.request<dynamic>(
        path,
        data: body,
        options: Options(
          method: method,
          contentType: 'application/json',
          validateStatus: (_) => true,
        ),
      );
      final status = res.statusCode ?? 0;
      final data = res.data;
      if (status >= 200 && status < 300) return data;
      final message = data is Map && data['error'] is String
          ? data['error'] as String
          : 'Something went wrong. Please try again.';
      throw ApiException(message, statusCode: status);
    } on DioException {
      throw ApiException('Cannot reach the server. Check your connection and try again.');
    }
  }

  /// Uploads one file as multipart form data and returns the decoded JSON body.
  Future<dynamic> sendFile(String path,
      {required String field, required List<int> bytes, required String filename}) async {
    try {
      final res = await _dio.post<dynamic>(
        path,
        data: FormData.fromMap({field: MultipartFile.fromBytes(bytes, filename: filename)}),
        options: Options(validateStatus: (_) => true),
      );
      final status = res.statusCode ?? 0;
      final data = res.data;
      if (status >= 200 && status < 300) return data;
      final message = data is Map && data['error'] is String
          ? data['error'] as String
          : 'Upload failed. Please try again.';
      throw ApiException(message, statusCode: status);
    } on DioException {
      throw ApiException('Cannot reach the server. Check your connection and try again.');
    }
  }

  /// Downloads raw bytes (e.g. the profile photo). Returns null on 404.
  Future<List<int>?> getBytes(String path) async {
    try {
      final res = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes, validateStatus: (_) => true),
      );
      final status = res.statusCode ?? 0;
      if (status == 404) return null;
      if (status >= 200 && status < 300) return res.data;
      throw ApiException('Could not load the image.', statusCode: status);
    } on DioException {
      throw ApiException('Cannot reach the server. Check your connection and try again.');
    }
  }

  /// Headers the video player needs for a streamed lesson: the bearer token and the session cookie.
  Future<Map<String, String>> mediaHeaders(Uri uri) async {
    final cookies = await _jar.loadForRequest(uri);
    return {
      if (token != null) 'Authorization': 'Bearer $token',
      if (cookies.isNotEmpty) 'Cookie': cookies.map((c) => '${c.name}=${c.value}').join('; '),
    };
  }

  /// Full URL for [path] (which starts with '/'), appended to the base so the base's path is kept.
  Uri resolve(String path) => Uri.parse('${_dio.options.baseUrl}$path');
}
