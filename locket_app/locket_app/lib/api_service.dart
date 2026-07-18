import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api';

  static String? _token;
  static Map<String, dynamic>? currentUser;

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final body = _decode(response);
    if (response.statusCode != 200) {
      throw ApiException(body['message']?.toString() ?? 'Đăng nhập thất bại');
    }

    _token = body['token']?.toString();
    currentUser = Map<String, dynamic>.from(body['user'] as Map);
    return currentUser!;
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
      }),
    );

    final body = _decode(response);
    if (response.statusCode != 201) {
      throw ApiException(body['message']?.toString() ?? 'Đăng ký thất bại');
    }

    _token = body['token']?.toString();
    currentUser = Map<String, dynamic>.from(body['user'] as Map);
    return currentUser!;
  }

  static void logout() {
    _token = null;
    currentUser = null;
  }

  static Future<Map<String, dynamic>> me() async {
    final response = await http.get(Uri.parse('$baseUrl/me'), headers: _headers);
    final body = _decode(response);
    _throwIfFailed(response, body);
    currentUser = Map<String, dynamic>.from(body);
    return currentUser!;
  }

  static Future<Map<String, dynamic>> updateAvatar(String avatar) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/me/avatar'),
      headers: _headers,
      body: jsonEncode({'avatar': avatar}),
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
    currentUser = Map<String, dynamic>.from(body as Map);
    return currentUser!;
  }

  static Future<List<Map<String, dynamic>>> posts() async {
    final response =
        await http.get(Uri.parse('$baseUrl/posts'), headers: _headers);
    final body = _decode(response);
    _throwIfFailed(response, body);
    return _asList(body);
  }

  static Future<Map<String, dynamic>> createPost({
    required String image,
    String mediaType = 'image',
    String caption = '',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/posts'),
      headers: _headers,
      body: jsonEncode({
        'image': image,
        'mediaType': mediaType,
        'caption': caption,
      }),
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
    return Map<String, dynamic>.from(body as Map);
  }

  static Future<void> deletePost(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/posts/$id'),
      headers: _headers,
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
  }

  static Future<List<Map<String, dynamic>>> friends() async {
    final response =
        await http.get(Uri.parse('$baseUrl/friends'), headers: _headers);
    final body = _decode(response);
    _throwIfFailed(response, body);
    return _asList(body);
  }

  static Future<Map<String, dynamic>> searchUserByEmail(String email) async {
    final uri = Uri.parse('$baseUrl/users/search').replace(
      queryParameters: {'email': email},
    );
    final response = await http.get(uri, headers: _headers);
    final body = _decode(response);
    _throwIfFailed(response, body);
    return Map<String, dynamic>.from(body as Map);
  }

  static Future<Map<String, dynamic>> addFriendByEmail(String email) async {
    final response = await http.post(
      Uri.parse('$baseUrl/friends'),
      headers: _headers,
      body: jsonEncode({'email': email}),
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
    return Map<String, dynamic>.from(body as Map);
  }

  static Future<Map<String, dynamic>> friendRequests() async {
    final response = await http.get(
      Uri.parse('$baseUrl/friend-requests'),
      headers: _headers,
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
    return Map<String, dynamic>.from(body as Map);
  }

  static Future<void> acceptFriendRequest(int id) async {
    final response = await http.post(
      Uri.parse('$baseUrl/friend-requests/$id/accept'),
      headers: _headers,
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
  }

  static Future<void> deleteFriendRequest(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/friend-requests/$id'),
      headers: _headers,
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
  }

  static Future<void> deleteFriend(int friendId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/friends/$friendId'),
      headers: _headers,
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
  }

  static Future<List<Map<String, dynamic>>> messages() async {
    final response =
        await http.get(Uri.parse('$baseUrl/messages'), headers: _headers);
    final body = _decode(response);
    _throwIfFailed(response, body);
    return _asList(body);
  }

  static Future<List<Map<String, dynamic>>> conversationMessages(
    int friendId,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/messages/$friendId'),
      headers: _headers,
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
    return _asList(body);
  }

  static Future<Map<String, dynamic>> sendMessage({
    required int receiverId,
    required String body,
    int? postId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/messages'),
      headers: _headers,
      body: jsonEncode({
        'receiverId': receiverId,
        'body': body,
        ...?postId == null ? null : {'postId': postId},
      }),
    );
    final responseBody = _decode(response);
    _throwIfFailed(response, responseBody);
    return Map<String, dynamic>.from(responseBody as Map);
  }

  static Future<void> deleteMessage(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/messages/$id'),
      headers: _headers,
    );
    final body = _decode(response);
    _throwIfFailed(response, body);
  }

  static dynamic _decode(http.Response response) {
    if (response.body.isEmpty) return {};
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  static List<Map<String, dynamic>> _asList(dynamic body) {
    return (body as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  static void _throwIfFailed(http.Response response, dynamic body) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final message = body is Map
        ? body['message']?.toString()
        : 'Không thể kết nối máy chủ';
    throw ApiException(message ?? 'Không thể kết nối máy chủ');
  }
}

class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}
