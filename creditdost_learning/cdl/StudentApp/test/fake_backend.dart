import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers the student API the way the Go backend (cdl/Backend/internal/httpapi) does for the
/// routes the app uses. Shapes match portal/store.go, tickets.go and student_extra.go.
class FakeBackend implements HttpClientAdapter {
  static const password = 'correct-horse-battery';
  static const token = 'test-token-123';

  Map<String, dynamic>? _me;
  final List<Map<String, dynamic>> _tickets = [];
  final Map<int, List<Map<String, dynamic>>> _messages = {};
  int _nextTicket = 2290;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final p = options.uri.path;
    final method = options.method;
    final body = options.data is Map ? Map<String, dynamic>.from(options.data as Map) : <String, dynamic>{};

    if (method == 'POST' && p == '/api/student/auth/register') {
      return _json({'status': 'account ready. Sign in to continue'}, 201);
    }
    if (method == 'POST' && p == '/api/student/auth/login') {
      if (body['password'] != password) return _json({'error': 'invalid email or password'}, 401);
      _me ??= {
        'id': 18,
        'name': 'Test Student',
        'email': body['email'],
        'mobile': '',
        'city': '',
        'state': '',
        'preferredLanguage': 'en',
        'hasAvatar': false,
      };
      return _json({'token': token, 'expiresInSeconds': 3600}, 200);
    }
    // The fake has no account for any mobile number, so the OTP step leads to account creation.
    if (method == 'POST' && p == '/api/student/auth/mobile-login') {
      return _json({'error': 'no account is registered with this mobile number', 'registered': false}, 404);
    }
    if (options.headers['Authorization'] != 'Bearer $token') {
      return _json({'error': 'sign in to continue'}, 401);
    }

    if (method == 'POST' && p == '/api/student/auth/logout') return _json({'status': 'signed out'}, 200);

    if (p == '/api/student/me') {
      if (method == 'PATCH') {
        _me!.addAll({
          'name': body['name'],
          'mobile': body['mobile'],
          'city': body['city'],
          'state': body['state'],
          'preferredLanguage': body['preferredLanguage'],
        });
      }
      return _json(_me!, 200);
    }
    if (p == '/api/student/me/avatar') return _json({'error': 'no profile photo'}, 404);

    if (p == '/api/student/languages') {
      return _json({
        'items': [
          {'code': 'en', 'name': 'English'},
          {'code': 'hi', 'name': 'Hindi'},
        ],
      }, 200);
    }
    if (p == '/api/student/catalogue') return _json([_card()], 200);
    if (p == '/api/student/case-studies') return _json({'items': [_caseStudy()]}, 200);
    if (p == '/api/student/courses/5') return _json(_detail(), 200);
    if (p == '/api/student/notifications') return _json({'items': <Object>[]}, 200);

    if (p == '/api/student/tickets' && method == 'GET') return _json({'items': _tickets}, 200);
    if (p == '/api/student/tickets' && method == 'POST') {
      final id = _nextTicket++;
      final now = DateTime.now().toUtc().toIso8601String();
      _tickets.insert(0, {
        'id': id,
        'reference': 'CD-T-$id',
        'category': body['category'],
        'subject': body['subject'],
        'status': 'open',
        'createdAt': now,
      });
      _messages[id] = [
        {'id': id * 10, 'authorType': 'student', 'authorName': 'Test Student', 'body': body['body'], 'hasAttachment': false, 'createdAt': now},
      ];
      return _json({'id': id}, 201);
    }
    final thread = RegExp(r'^/api/student/tickets/(\d+)$').firstMatch(p);
    if (thread != null && method == 'GET') {
      final id = int.parse(thread.group(1)!);
      final t = _tickets.firstWhere((t) => t['id'] == id, orElse: () => {});
      if (t.isEmpty) return _json({'error': 'ticket not found'}, 404);
      return _json({...t, 'resolvedAt': null, 'messages': _messages[id] ?? []}, 200);
    }
    final reply = RegExp(r'^/api/student/tickets/(\d+)/messages$').firstMatch(p);
    if (reply != null && method == 'POST') {
      final id = int.parse(reply.group(1)!);
      _messages[id]!.add({
        'id': id * 10 + _messages[id]!.length,
        'authorType': 'student',
        'authorName': 'Test Student',
        'body': body['body'],
        'hasAttachment': false,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });
      final t = _tickets.firstWhere((t) => t['id'] == id);
      return _json({...t, 'resolvedAt': null, 'messages': _messages[id]}, 200);
    }

    if (RegExp(r'^/api/student/modules/\d+/progress$').hasMatch(p)) return _json({'status': 'saved'}, 200);
    return _json({'error': 'not found'}, 404);
  }

  static Map<String, dynamic> _caseStudy() => {
        'id': 1,
        'code': 'CS-01',
        'issue': 'Late payment',
        'title': 'Three missed credit card EMIs',
        'bureau': 'CIBIL',
        'scoreBefore': 612,
        'scoreAfter': 731,
        'reportDate': '2026-11-12',
        'found': 'Three late-payment marks on one card over 4 months.',
        'result': 'Late-payment marks removed after bank confirmation.',
        'rows': [
          {'account': 'HDFC Credit Card', 'status': '30/60 days late', 'flag': true},
          {'account': 'SBI Personal Loan', 'status': 'Standard', 'flag': false},
        ],
        'steps': ['Collected bank statements', 'Sent a goodwill request'],
        'published': true,
      };

  static Map<String, dynamic> _card() => {
        'id': 5,
        'slug': 'test-course',
        'title': 'Test Course',
        'category': 'Credit Consultancy',
        'instructors': ['Ram'],
        'pricePaise': 500000,
        'mrpPaise': null,
        'hasThumbnail': false,
        'modules': 3,
        'freeModules': 2,
        'enrolled': false,
        'completedModules': 0,
      };

  /// Same three modules as the dev course in the local database: two free previews and one locked.
  static Map<String, dynamic> _detail() => {
        ..._card(),
        'description': 'Testing....',
        'modules': [
          {
            'id': 8, 'moduleNumber': 1, 'title': 'Chapter 1', 'description': '', 'durationSeconds': 600,
            'isFreePreview': true, 'isNew': false, 'ready': true, 'locked': false, 'completed': false, 'watchedSeconds': 0,
          },
          {
            'id': 12, 'moduleNumber': 2, 'title': 'Chapter 2', 'description': '', 'durationSeconds': 60,
            'isFreePreview': false, 'isNew': false, 'ready': true, 'locked': true, 'completed': false, 'watchedSeconds': 0,
          },
          {
            'id': 13, 'moduleNumber': 3, 'title': 'Chapter 3', 'description': '', 'durationSeconds': 600,
            'isFreePreview': true, 'isNew': false, 'ready': true, 'locked': false, 'completed': false, 'watchedSeconds': 0,
          },
        ],
      };

  static ResponseBody _json(Object data, int status) => ResponseBody.fromString(
        jsonEncode(data),
        status,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
}
