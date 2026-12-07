import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:loopkos_flutter/core/constants.dart';
import 'package:loopkos_flutter/services/api_service.dart';

void main() {
  group('ApiService.buildHeaders', () {
    test('includes JSON content type and anon bearer token without user token', () {
      final headers = ApiService.buildHeaders();
      expect(headers['Content-Type'], 'application/json');
      expect(headers['Authorization'], 'Bearer ${AppConstants.publicAnonKey}');
      expect(headers.containsKey('X-User-Token'), isFalse);
    });

    test('attaches X-User-Token when token is provided', () {
      final headers = ApiService.buildHeaders('user-jwt-123');
      expect(headers['X-User-Token'], 'user-jwt-123');
    });

    test('omits X-User-Token when token is empty', () {
      final headers = ApiService.buildHeaders('');
      expect(headers.containsKey('X-User-Token'), isFalse);
    });
  });

  group('ApiService.parseResponse', () {
    test('returns decoded JSON map for 2xx response', () {
      final res = http.Response('{"products":[{"id":"1"}]}', 200);
      final parsed = ApiService.parseResponse(res);
      expect(parsed['products'], isA<List>());
      expect((parsed['products'] as List).length, 1);
    });

    test('returns empty map for 204 empty response', () {
      final res = http.Response('', 204);
      expect(ApiService.parseResponse(res), isEmpty);
    });

    test('throws server error message on 4xx JSON error', () {
      final res = http.Response('{"error":"Email sudah terdaftar"}', 400);
      expect(
        () => ApiService.parseResponse(res),
        throwsA(
          predicate((e) => e.toString().contains('Email sudah terdaftar')),
        ),
      );
    });

    test('handles non-JSON 502 HTML error without crashing on FormatException', () {
      final res = http.Response('<html><body>502 Bad Gateway</body></html>', 502);
      expect(
        () => ApiService.parseResponse(res, fallbackError: 'Upload gagal'),
        throwsA(
          predicate((e) => e.toString().contains('Upload gagal (HTTP 502)')),
        ),
      );
    });

    test('throws clean error when 200 response contains invalid JSON', () {
      final res = http.Response('not-valid-json', 200);
      expect(
        () => ApiService.parseResponse(res),
        throwsA(
          predicate((e) => e.toString().contains('Respons server tidak valid.')),
        ),
      );
    });
  });
}
