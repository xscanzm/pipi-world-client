import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'pipi_config.dart';
import 'pipi_models.dart';

class PipiApiException implements Exception {
  const PipiApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class PipiApi {
  PipiApi({List<String>? baseUrls})
    : _baseUrls = List<String>.from(
        baseUrls != null && baseUrls.isNotEmpty
            ? baseUrls
            : [PipiConfig.defaultApiBaseUrl],
      ) {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 12),
        headers: const {
          'X-Pipi-Client': '1',
          'Accept': 'application/json',
        },
        validateStatus: (status) => status != null && status < 600,
      ),
    );
    // Always bypass local proxy so login/status/renewal work even if tunnel is expired or broken.
    _dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.findProxy = (_) => 'DIRECT';
        return client;
      },
    );
  }

  late final Dio _dio;
  final List<String> _baseUrls;

  List<String> get baseUrls => List.unmodifiable(_baseUrls);

  void updateBaseUrls(List<String> urls) {
    final cleaned = urls
        .map((e) => e.trim().replaceAll(RegExp(r'/+$'), ''))
        .where((e) => e.startsWith('http://') || e.startsWith('https://'))
        .toList();
    if (cleaned.isEmpty) return;
    _baseUrls
      ..clear()
      ..addAll(cleaned);
  }

  Future<Response<dynamic>> _requestWithFallback(
    String path, {
    required String method,
    Map<String, dynamic>? data,
    String? token,
    ResponseType responseType = ResponseType.json,
  }) async {
    Object? lastError;
    for (var i = 0; i < _baseUrls.length; i++) {
      final base = _baseUrls[i];
      final url = path.startsWith('http://') || path.startsWith('https://')
          ? path
          : '$base$path';
      try {
        final headers = <String, dynamic>{
          'X-Pipi-Client': '1',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        };
        final resp = await _dio.request<dynamic>(
          url,
          data: data,
          options: Options(
            method: method,
            headers: headers,
            responseType: responseType,
          ),
        );
        return resp;
      } on DioException catch (e) {
        lastError = e;
        if (path.startsWith('http')) break;
      } catch (e) {
        lastError = e;
        if (path.startsWith('http')) break;
      }
    }
    throw PipiApiException(
      lastError is DioException
          ? '网络连接失败，请检查网络后重试'
          : '请求异常：${lastError ?? "未知错误"}',
    );
  }

  Map<String, dynamic> _asJsonMap(Response<dynamic> resp) {
    final body = resp.data;
    if (body is Map<String, dynamic>) return body;
    if (body is Map) return Map<String, dynamic>.from(body);
    return const {};
  }

  void _throwIfError(Response<dynamic> resp, String fallback) {
    final status = resp.statusCode ?? 0;
    if (status >= 200 && status < 300) return;
    final map = _asJsonMap(resp);
    final msg = (map['error'] as String?)?.trim();
    throw PipiApiException(
      msg != null && msg.isNotEmpty ? msg : fallback,
      statusCode: status,
    );
  }

  Future<PipiBootstrap> fetchBootstrap() async {
    final resp = await _requestWithFallback(
      '/api/client/bootstrap',
      method: 'GET',
    );
    _throwIfError(resp, '获取客户端配置失败');
    final bs = PipiBootstrap.fromJson(_asJsonMap(resp));
    if (bs.apiBaseUrls.isNotEmpty) {
      updateBaseUrls(bs.apiBaseUrls);
    }
    return bs;
  }

  Future<({String accessToken, PipiUser user})> login({
    required String username,
    required String password,
  }) async {
    final resp = await _requestWithFallback(
      '/api/login',
      method: 'POST',
      data: {
        'username': username.trim(),
        'password': password,
        'clientMode': true,
      },
    );
    _throwIfError(resp, '登录失败，请检查账号和密码');
    final map = _asJsonMap(resp);
    final token = (map['accessToken'] as String?) ?? '';
    if (token.isEmpty) {
      throw const PipiApiException('服务端未返回登录凭证，请稍后重试');
    }
    final user = PipiUser.fromJson(
      Map<String, dynamic>.from((map['user'] as Map?) ?? const {}),
    );
    return (accessToken: token, user: user);
  }

  Future<({String accessToken, PipiUser user})> register({
    required String username,
    required String displayName,
    required String password,
  }) async {
    final resp = await _requestWithFallback(
      '/api/register',
      method: 'POST',
      data: {
        'username': username.trim(),
        'displayName': displayName.trim(),
        'password': password,
        'clientMode': true,
      },
    );
    _throwIfError(resp, '注册失败，请检查输入信息');
    final map = _asJsonMap(resp);
    final token = (map['accessToken'] as String?) ?? '';
    if (token.isEmpty) {
      throw const PipiApiException('服务端未返回登录凭证，请稍后重试');
    }
    final user = PipiUser.fromJson(
      Map<String, dynamic>.from((map['user'] as Map?) ?? const {}),
    );
    return (accessToken: token, user: user);
  }

  /// Never passes ?sync=1 to avoid triggering full-user Xray sync on the 2GB server.
  Future<PipiMeResponse> fetchMe(String token) async {
    final resp = await _requestWithFallback(
      '/api/me',
      method: 'GET',
      token: token,
    );
    _throwIfError(resp, '获取账号状态失败');
    return PipiMeResponse.fromJson(_asJsonMap(resp));
  }

  Future<PipiUser> claimPayment(String token, String planKey) async {
    final resp = await _requestWithFallback(
      '/api/me/claim-payment',
      method: 'POST',
      token: token,
      data: {'plan': planKey},
    );
    _throwIfError(resp, '提交付款通知失败');
    final map = _asJsonMap(resp);
    return PipiUser.fromJson(
      Map<String, dynamic>.from((map['user'] as Map?) ?? const {}),
    );
  }

  Future<void> rotateSubToken(String token) async {
    final resp = await _requestWithFallback(
      '/api/me/rotate-sub',
      method: 'POST',
      token: token,
    );
    _throwIfError(resp, '重置专属连接失败');
  }

  Future<void> changePassword(
    String token, {
    required String oldPassword,
    required String newPassword,
  }) async {
    final resp = await _requestWithFallback(
      '/api/me/password',
      method: 'POST',
      token: token,
      data: {'oldPassword': oldPassword, 'newPassword': newPassword},
    );
    _throwIfError(resp, '修改密码失败');
  }

  Future<void> logout(String token) async {
    try {
      await _requestWithFallback(
        '/api/logout',
        method: 'POST',
        token: token,
      );
    } catch (_) {
      // Best-effort remote logout
    }
  }

  Future<Uint8List> fetchBytes(String url) async {
    final resp = await _requestWithFallback(
      url,
      method: 'GET',
      responseType: ResponseType.bytes,
    );
    final status = resp.statusCode ?? 0;
    if (status < 200 || status >= 300 || resp.data == null) {
      throw PipiApiException('下载图片失败', statusCode: status);
    }
    final data = resp.data;
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    throw const PipiApiException('图片数据格式异常');
  }
}
