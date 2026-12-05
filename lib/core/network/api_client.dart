import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  String? _token;
  Duration timeout = const Duration(seconds: 8);

  void setToken(String? token) {
    _token = token;
  }

  String? get token => _token;

  Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<dynamic> get(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw Exception('Request to $url timed out.');
    } catch (e) {
      throw Exception('GET $url failed: $e');
    }
  }

  Future<dynamic> post(String url, Map<String, dynamic> body) async {
    try {
      final response = await http
          .post(
            Uri.parse(url),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw Exception('Request to $url timed out.');
    } catch (e) {
      throw Exception('POST $url failed: $e');
    }
  }

  Future<dynamic> put(String url, dynamic body) async {
    try {
      final response = await http
          .put(
            Uri.parse(url),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw Exception('Request to $url timed out.');
    } catch (e) {
      throw Exception('PUT $url failed: $e');
    }
  }

  Future<dynamic> delete(String url) async {
    try {
      final response = await http
          .delete(Uri.parse(url), headers: _headers)
          .timeout(timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw Exception('Request to $url timed out.');
    } catch (e) {
      throw Exception('DELETE $url failed: $e');
    }
  }

  Future<bool> checkHealth(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 3));
      return response.statusCode >= 200 && response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  dynamic _processResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return response.body;
      }
    } else {
      String errMsg = 'Request failed (${response.statusCode})';
      try {
        final body = jsonDecode(response.body);
        if (body is Map && body.containsKey('error')) {
          errMsg = body['error'].toString();
        } else if (body is Map && body.containsKey('message')) {
          errMsg = body['message'].toString();
        }
      } catch (_) {}
      throw Exception(errMsg);
    }
  }
}
