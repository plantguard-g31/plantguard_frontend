import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import 'services/history_item_model.dart';
import 'treatment_library_item_model.dart';
import 'user_cache.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  static const String baseUrl = 'https://jeshik.dpdns.org/api/v1';

  static String _currentLanguage = 'en';

  static String get currentLanguage => _currentLanguage;
  static bool get isNepali => _currentLanguage == 'ne';

  static void setCurrentLanguage(String languageCode) {
    if (languageCode == 'en' || languageCode == 'ne') {
      _currentLanguage = languageCode;
    }
  }

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _notificationsEnabledKey = 'notifications_enabled';

  // ---------------- REGISTER ----------------
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final http.Response res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{
        'name': name,
        'email': email,
        'password': password,
        'confirm_password': confirmPassword,
      }),
    );

    if (res.statusCode == 201) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- LOGIN ----------------
  static Future<void> login({
    required String email,
    required String password,
  }) async {
    final http.Response res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{'email': email, 'password': password}),
    );

    if (res.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(res.body) as Map<String, dynamic>;

      await _storage.write(
        key: 'access_token',
        value: data['access_token']?.toString(),
      );

      await _storage.write(
        key: 'refresh_token',
        value: data['refresh_token']?.toString(),
      );

      print('LOGIN SUCCESS - ACCESS AND REFRESH TOKEN SAVED');

      return;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- FORGOT PASSWORD ----------------
  static Future<String> forgotPassword({required String email}) async {
    final http.Response res = await http.post(
      Uri.parse('$baseUrl/auth/forgot-password'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(<String, dynamic>{'email': email.trim().toLowerCase()}),
    );

    print('FORGOT PASSWORD STATUS: ${res.statusCode}');
    print('FORGOT PASSWORD RESPONSE: ${res.body}');

    if (res.statusCode == 200) {
      final dynamic data = jsonDecode(res.body);

      if (data is Map<String, dynamic>) {
        return data['message']?.toString() ??
            data['message_en']?.toString() ??
            'If this email is registered, you will receive a reset code shortly.';
      }

      return 'If this email is registered, you will receive a reset code shortly.';
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- RESET PASSWORD ----------------
  static Future<String> resetPassword({
    required String email,
    required String otpCode,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    final http.Response res = await http.post(
      Uri.parse('$baseUrl/auth/reset-password'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(<String, dynamic>{
        'email': email.trim().toLowerCase(),
        'otp_code': otpCode.trim(),
        'new_password': newPassword,
        'confirm_new_password': confirmNewPassword,
      }),
    );

    print('RESET PASSWORD STATUS: ${res.statusCode}');
    print('RESET PASSWORD RESPONSE: ${res.body}');

    if (res.statusCode == 200) {
      final dynamic data = jsonDecode(res.body);

      if (data is Map<String, dynamic>) {
        return data['message']?.toString() ??
            data['message_en']?.toString() ??
            'Password reset successful. Please login with your new password.';
      }

      return 'Password reset successful. Please login with your new password.';
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- TOKEN HELPERS ----------------
  static Future<String?> getToken() async {
    return _storage.read(key: 'access_token');
  }

  static Future<String?> getRefreshToken() async {
    return _storage.read(key: 'refresh_token');
  }

  static Future<void> _saveAccessToken(String token) async {
    await _storage.write(key: 'access_token', value: token);
  }

  static Future<void> _saveRefreshToken(String token) async {
    await _storage.write(key: 'refresh_token', value: token);
  }

  static Future<void> clearTokens() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');

    await UserCache.clearUser();

    _currentLanguage = 'en';
  }

  // ---------------- REFRESH TOKEN ----------------
  static Future<bool> refreshAccessToken() async {
    final String? savedRefreshToken = await getRefreshToken();

    if (savedRefreshToken == null || savedRefreshToken.isEmpty) {
      return false;
    }

    try {
      final http.Response res = await http.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(<String, dynamic>{'refresh_token': savedRefreshToken}),
      );

      print('REFRESH STATUS: ${res.statusCode}');
      print('REFRESH RESPONSE: ${res.body}');

      if (res.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(res.body) as Map<String, dynamic>;

        if (data['access_token'] != null) {
          await _saveAccessToken(data['access_token'].toString());
        }

        if (data['refresh_token'] != null) {
          await _saveRefreshToken(data['refresh_token'].toString());
        }

        return true;
      }

      return false;
    } catch (error) {
      print('REFRESH TOKEN ERROR: $error');

      return false;
    }
  }

  // ---------------- AUTO RETRY NORMAL API CALLS ----------------
  static Future<http.Response> _sendWithAutoRefresh(
    Future<http.Response> Function(String token) requestFunction,
  ) async {
    final String? token = await getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please login again.');
    }

    http.Response res = await requestFunction(token);

    if (res.statusCode != 401) {
      return res;
    }

    print('ACCESS TOKEN EXPIRED - TRYING REFRESH TOKEN');

    final bool refreshed = await refreshAccessToken();

    if (!refreshed) {
      await clearTokens();

      throw Exception('Session expired. Please login again.');
    }

    final String? newToken = await getToken();

    if (newToken == null || newToken.isEmpty) {
      await clearTokens();

      throw Exception('Session expired. Please login again.');
    }

    print('RETRYING ORIGINAL REQUEST WITH NEW ACCESS TOKEN');

    res = await requestFunction(newToken);

    if (res.statusCode == 401) {
      await clearTokens();

      throw Exception('Session expired. Please login again.');
    }

    return res;
  }

  // ---------------- AUTO RETRY MULTIPART API CALLS ----------------
  static Future<http.StreamedResponse> _sendMultipartWithAutoRefresh(
    Future<http.MultipartRequest> Function(String token) requestBuilder,
  ) async {
    final String? token = await getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please login again.');
    }

    http.MultipartRequest request = await requestBuilder(token);

    http.StreamedResponse response = await request.send();

    if (response.statusCode != 401) {
      return response;
    }

    print('MULTIPART ACCESS TOKEN EXPIRED - TRYING REFRESH TOKEN');

    final bool refreshed = await refreshAccessToken();

    if (!refreshed) {
      await clearTokens();

      throw Exception('Session expired. Please login again.');
    }

    final String? newToken = await getToken();

    if (newToken == null || newToken.isEmpty) {
      await clearTokens();

      throw Exception('Session expired. Please login again.');
    }

    print('RETRYING MULTIPART REQUEST WITH NEW ACCESS TOKEN');

    request = await requestBuilder(newToken);

    response = await request.send();

    if (response.statusCode == 401) {
      await clearTokens();

      throw Exception('Session expired. Please login again.');
    }

    return response;
  }

  // ---------------- AUTH HEADERS ----------------
  static Future<Map<String, String>> authHeaders() async {
    final String? token = await getToken();

    return <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ---------------- UPDATE LANGUAGE PREFERENCE ----------------
  static Future<String> updateLanguagePreference({
    required String languageCode,
  }) async {
    if (languageCode != 'en' && languageCode != 'ne') {
      throw Exception('Invalid language. Select English or Nepali.');
    }

    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.put(
        Uri.parse('$baseUrl/user/language'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(<String, dynamic>{'language_pref': languageCode}),
      );
    });

    print('LANGUAGE STATUS: ${res.statusCode}');
    print('LANGUAGE RESPONSE: ${res.body}');

    if (res.statusCode == 200) {
      final dynamic decoded = jsonDecode(res.body);

      if (decoded is Map<String, dynamic>) {
        final String savedLanguage =
            decoded['language_pref']?.toString() ?? languageCode;

        setCurrentLanguage(savedLanguage);

        return decoded['message']?.toString() ??
            'Language preference updated successfully.';
      }

      setCurrentLanguage(languageCode);

      return 'Language preference updated successfully.';
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- GET CURRENT USER ----------------
  static Future<Map<String, dynamic>> getCurrentUser() async {
    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.get(
        Uri.parse('$baseUrl/user/me'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    });

    print('PROFILE STATUS: ${res.statusCode}');
    print('PROFILE RESPONSE: ${res.body}');

    if (res.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(res.body) as Map<String, dynamic>;

      final String languagePreference =
          data['language_pref']?.toString() ?? 'en';

      setCurrentLanguage(languagePreference);

      final Map<String, dynamic> cachedUser = await UserCache.getUser();

      cachedUser.addAll(data);

      if (data['profile_picture_url'] != null) {
        cachedUser['photo_url'] = data['profile_picture_url'];
      }

      await UserCache.saveUser(cachedUser);

      return data;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- UPLOAD PROFILE PHOTO ----------------
  static Future<String?> uploadProfilePhoto(String imagePath) async {
    final File imageFile = File(imagePath);

    if (!await imageFile.exists()) {
      throw Exception('The selected profile image could not be found.');
    }

    final Uint8List originalBytes = await imageFile.readAsBytes();

    if (originalBytes.isEmpty) {
      throw Exception('The selected profile image is empty.');
    }

    print(
      'PROFILE PHOTO ORIGINAL SIZE: '
      '${originalBytes.length} bytes',
    );

    final img.Image? decodedImage = img.decodeImage(originalBytes);

    if (decodedImage == null) {
      throw Exception(
        'The selected image format is not supported. Please use a JPG or PNG image.',
      );
    }

    final img.Image orientedImage = img.bakeOrientation(decodedImage);

    late final img.Image processedImage;

    if (orientedImage.width > 1600 || orientedImage.height > 1600) {
      if (orientedImage.width >= orientedImage.height) {
        processedImage = img.copyResize(orientedImage, width: 1600);
      } else {
        processedImage = img.copyResize(orientedImage, height: 1600);
      }
    } else {
      processedImage = orientedImage;
    }

    final Uint8List jpegBytes = img.encodeJpg(processedImage, quality: 85);

    if (jpegBytes.isEmpty) {
      throw Exception('The profile image could not be processed.');
    }

    print(
      'PROFILE PHOTO JPEG SIZE: '
      '${jpegBytes.length} bytes',
    );

    final http.StreamedResponse response = await _sendMultipartWithAutoRefresh((
      String token,
    ) async {
      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/user/profile-photo'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          jpegBytes,
          filename: 'profile_photo.jpg',
          contentType: MediaType('image', 'jpeg'),
        ),
      );

      return request;
    });

    final String responseBody = await response.stream.bytesToString();

    print('UPLOAD STATUS: ${response.statusCode}');
    print('UPLOAD RESPONSE: $responseBody');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (responseBody.trim().isEmpty) {
        return null;
      }

      final dynamic decodedResponse = jsonDecode(responseBody);

      if (decodedResponse is Map<String, dynamic>) {
        return decodedResponse['profile_picture_url']?.toString();
      }

      return null;
    }

    throw Exception(_readBackendError(responseBody));
  }

  // ---------------- DIAGNOSE PLANT IMAGE ----------------
  static Future<Map<String, dynamic>> diagnosePlantImage({
    required String imagePath,
    String cropType = 'tomato',
  }) async {
    final Uri uri = Uri.parse('$baseUrl/diagnose/').replace(
      queryParameters: <String, String>{
        'crop_type': cropType,
        'lang': currentLanguage,
      },
    );

    print('DIAGNOSE LANGUAGE: $currentLanguage');
    print('DIAGNOSE URL: $uri');

    final http.StreamedResponse response = await _sendMultipartWithAutoRefresh((
      String token,
    ) async {
      final http.MultipartRequest request = http.MultipartRequest('POST', uri);

      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.files.add(await http.MultipartFile.fromPath('file', imagePath));

      return request;
    });

    final String responseBody = await response.stream.bytesToString();

    print('DIAGNOSE STATUS: ${response.statusCode}');
    print('DIAGNOSE RESPONSE: $responseBody');

    if (response.statusCode == 200) {
      return jsonDecode(responseBody) as Map<String, dynamic>;
    }

    throw Exception(_readBackendError(responseBody));
  }

  // ---------------- GET HISTORY LIST ----------------
  static Future<List<HistoryItemModel>> getHistoryList({
    int limit = 10,
    int offset = 0,
  }) async {
    final Uri uri = Uri.parse('$baseUrl/history/').replace(
      queryParameters: <String, String>{
        'limit': limit.toString(),
        'offset': offset.toString(),
      },
    );

    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.get(
        uri,
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    });

    print('HISTORY STATUS: ${res.statusCode}');
    print('HISTORY RESPONSE: ${res.body}');

    if (res.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(res.body) as Map<String, dynamic>;

      final dynamic items = data['items'];

      if (items is List) {
        return items
            .map(
              (dynamic item) =>
                  HistoryItemModel.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      }

      return <HistoryItemModel>[];
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- GET HISTORY DETAIL ----------------
  static Future<Map<String, dynamic>> getHistoryDetail(String historyId) async {
    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.get(
        Uri.parse('$baseUrl/history/$historyId'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    });

    print(
      'HISTORY DETAIL STATUS: '
      '${res.statusCode}',
    );

    print(
      'HISTORY DETAIL RESPONSE: '
      '${res.body}',
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- DELETE HISTORY ITEM ----------------
  static Future<void> deleteHistoryItem(String historyId) async {
    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.delete(
        Uri.parse('$baseUrl/history/$historyId'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    });

    print(
      'DELETE HISTORY STATUS: '
      '${res.statusCode}',
    );

    print(
      'DELETE HISTORY RESPONSE: '
      '${res.body}',
    );

    if (res.statusCode == 200 || res.statusCode == 204) {
      return;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- GET TREATMENT LIBRARY ----------------
  static Future<List<TreatmentLibraryItemModel>> getTreatmentLibrary({
    String? cropType,
    String search = '',
    String? lang,
  }) async {
    final String selectedLanguage = lang == 'en' || lang == 'ne'
        ? lang!
        : currentLanguage;

    final Map<String, String> queryParams = <String, String>{
      'lang': selectedLanguage,
    };

    if (cropType != null && cropType.isNotEmpty) {
      queryParams['crop_type'] = cropType;
    }

    if (search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final Uri uri = Uri.parse(
      '$baseUrl/treatments/library',
    ).replace(queryParameters: queryParams);

    print(
      'TREATMENT LIBRARY LANGUAGE: '
      '$selectedLanguage',
    );

    print('TREATMENT LIBRARY URL: $uri');

    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.get(
        uri,
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    });

    print(
      'TREATMENT LIBRARY STATUS: '
      '${res.statusCode}',
    );

    print(
      'TREATMENT LIBRARY RESPONSE: '
      '${res.body}',
    );

    if (res.statusCode == 200) {
      final dynamic decoded = jsonDecode(res.body);

      if (decoded is List) {
        return decoded
            .map(
              (dynamic item) => TreatmentLibraryItemModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList();
      }

      if (decoded is Map<String, dynamic>) {
        final dynamic items =
            decoded['items'] ??
            decoded['data'] ??
            decoded['treatments'] ??
            decoded['results'];

        if (items is List) {
          return items
              .map(
                (dynamic item) => TreatmentLibraryItemModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList();
        }
      }

      return <TreatmentLibraryItemModel>[];
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- GET ANALYTICS ----------------
  static Future<Map<String, dynamic>> getAnalytics({
    String? cropType,
    int days = 30,
  }) async {
    if (days != 7 && days != 30 && days != 90) {
      throw Exception('Analytics period must be 7, 30, or 90 days.');
    }

    final String endpoint = cropType == null || cropType.trim().isEmpty
        ? '$baseUrl/analytics/'
        : '$baseUrl/analytics/crop/$cropType';

    final Uri uri = Uri.parse(
      endpoint,
    ).replace(queryParameters: <String, String>{'days': days.toString()});

    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.get(
        uri,
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    });

    print('ANALYTICS URL: $uri');
    print('ANALYTICS STATUS: ${res.statusCode}');
    print('ANALYTICS RESPONSE: ${res.body}');

    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- GET LOCAL NOTIFICATION SWITCH STATE ----------------
  static Future<bool> getNotificationsEnabled() async {
    final String? storedValue = await _storage.read(
      key: _notificationsEnabledKey,
    );

    return storedValue == 'true';
  }

  static Future<void> _saveNotificationsEnabled(bool enabled) async {
    await _storage.write(
      key: _notificationsEnabledKey,
      value: enabled ? 'true' : 'false',
    );
  }

  // ---------------- UPDATE FCM TOKEN ----------------
  static Future<String> updateFcmToken({required String fcmToken}) async {
    final String cleanedToken = fcmToken.trim();

    if (cleanedToken.isEmpty) {
      throw Exception('The Firebase notification token is empty.');
    }

    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.post(
        Uri.parse('$baseUrl/notifications/fcm-token'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(<String, dynamic>{'fcm_token': cleanedToken}),
      );
    });

    print('FCM TOKEN STATUS: ${res.statusCode}');
    print('FCM TOKEN RESPONSE: ${res.body}');

    if (res.statusCode >= 200 && res.statusCode < 300) {
      const String fallbackMessage =
          'Notification device registered successfully.';

      if (res.body.trim().isEmpty) {
        return fallbackMessage;
      }

      try {
        final dynamic decoded = jsonDecode(res.body);

        if (decoded is Map<String, dynamic>) {
          return decoded['message']?.toString() ??
              decoded['message_en']?.toString() ??
              fallbackMessage;
        }
      } catch (_) {
        return fallbackMessage;
      }

      return fallbackMessage;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- TURN NOTIFICATIONS ON OR OFF ----------------
  static Future<String> updateNotificationPreferences({
    required bool enabled,
  }) async {
    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.put(
        Uri.parse('$baseUrl/notifications/preferences'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(<String, dynamic>{
          'treatment_reminders_enabled': enabled,
          'follow_ups_enabled': enabled,
          'crop_recommendations_enabled': enabled,
        }),
      );
    });

    print(
      'NOTIFICATION PREFERENCES STATUS: '
      '${res.statusCode}',
    );

    print(
      'NOTIFICATION PREFERENCES RESPONSE: '
      '${res.body}',
    );

    if (res.statusCode >= 200 && res.statusCode < 300) {
      await _saveNotificationsEnabled(enabled);

      final String fallbackMessage = enabled
          ? 'Notifications turned on successfully.'
          : 'Notifications turned off successfully.';

      if (res.body.trim().isEmpty) {
        return fallbackMessage;
      }

      try {
        final dynamic decoded = jsonDecode(res.body);

        if (decoded is Map<String, dynamic>) {
          return decoded['message']?.toString() ??
              decoded['message_en']?.toString() ??
              fallbackMessage;
        }
      } catch (_) {
        return fallbackMessage;
      }

      return fallbackMessage;
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- CHANGE PASSWORD ----------------
  static Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final http.Response res = await _sendWithAutoRefresh((String token) {
      return http.put(
        Uri.parse('$baseUrl/user/change-password'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(<String, dynamic>{
          'current_password': currentPassword,
          'new_password': newPassword,
          'confirm_password': confirmPassword,
        }),
      );
    });

    print(
      'CHANGE PASSWORD STATUS: '
      '${res.statusCode}',
    );

    print(
      'CHANGE PASSWORD RESPONSE: '
      '${res.body}',
    );

    if (res.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(res.body) as Map<String, dynamic>;

      return data['message']?.toString() ??
          'Password changed successfully. Please login again.';
    }

    throw Exception(_readBackendError(res.body));
  }

  // ---------------- LOGOUT BACKEND + LOCAL ----------------
  static Future<void> logout() async {
    try {
      String? accessToken = await getToken();

      String? refreshTokenValue = await getRefreshToken();

      if (accessToken != null && accessToken.isNotEmpty) {
        http.Response logoutResponse = await _sendLogoutRequest(
          accessToken: accessToken,
          refreshTokenValue: refreshTokenValue,
        );

        print(
          'LOGOUT STATUS: '
          '${logoutResponse.statusCode}',
        );

        print(
          'LOGOUT RESPONSE: '
          '${logoutResponse.body}',
        );

        if (logoutResponse.statusCode == 401) {
          final bool refreshed = await refreshAccessToken();

          if (refreshed) {
            accessToken = await getToken();
            refreshTokenValue = await getRefreshToken();

            if (accessToken != null && accessToken.isNotEmpty) {
              logoutResponse = await _sendLogoutRequest(
                accessToken: accessToken,
                refreshTokenValue: refreshTokenValue,
              );

              print(
                'LOGOUT RETRY STATUS: '
                '${logoutResponse.statusCode}',
              );

              print(
                'LOGOUT RETRY RESPONSE: '
                '${logoutResponse.body}',
              );
            }
          }
        }
      }
    } catch (error) {
      print('BACKEND LOGOUT ERROR IGNORED: $error');
    } finally {
      await clearTokens();
    }
  }

  static Future<http.Response> _sendLogoutRequest({
    required String accessToken,
    required String? refreshTokenValue,
  }) async {
    return http.post(
      Uri.parse('$baseUrl/auth/logout'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(<String, dynamic>{
        'refresh_token': refreshTokenValue ?? '',
      }),
    );
  }

  // ---------------- ERROR READER ----------------
  static String? _localizedMessageFromMap(Map<String, dynamic> data) {
    final String preferredKey = currentLanguage == 'ne'
        ? 'message_ne'
        : 'message_en';

    final String fallbackKey = currentLanguage == 'ne'
        ? 'message_en'
        : 'message_ne';

    final dynamic preferredMessage = data[preferredKey];

    if (preferredMessage != null &&
        preferredMessage.toString().trim().isNotEmpty) {
      return preferredMessage.toString().trim();
    }

    final dynamic normalMessage = data['message'];

    if (normalMessage != null && normalMessage.toString().trim().isNotEmpty) {
      return normalMessage.toString().trim();
    }

    final dynamic fallbackMessage = data[fallbackKey];

    if (fallbackMessage != null &&
        fallbackMessage.toString().trim().isNotEmpty) {
      return fallbackMessage.toString().trim();
    }

    final dynamic errorMessage = data['error'];

    if (errorMessage != null && errorMessage.toString().trim().isNotEmpty) {
      return errorMessage.toString().trim();
    }

    return null;
  }

  static String _readBackendError(String responseBody) {
    try {
      final dynamic decoded = jsonDecode(responseBody);

      if (decoded is Map) {
        final Map<String, dynamic> data = Map<String, dynamic>.from(decoded);

        final String? topLevelMessage = _localizedMessageFromMap(data);

        if (topLevelMessage != null) {
          return topLevelMessage;
        }

        final dynamic detail = data['detail'];

        if (detail is Map) {
          final String? detailMessage = _localizedMessageFromMap(
            Map<String, dynamic>.from(detail),
          );

          if (detailMessage != null) {
            return detailMessage;
          }
        }

        if (detail is List) {
          final List<String> messages = <String>[];

          for (final dynamic item in detail) {
            if (item is Map) {
              final Map<String, dynamic> detailItem = Map<String, dynamic>.from(
                item,
              );

              final String? localizedMessage = _localizedMessageFromMap(
                detailItem,
              );

              if (localizedMessage != null) {
                messages.add(localizedMessage);

                continue;
              }

              final dynamic validationMessage = detailItem['msg'];

              if (validationMessage != null &&
                  validationMessage.toString().trim().isNotEmpty) {
                messages.add(validationMessage.toString().trim());
              }
            }
          }

          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }

        if (detail != null && detail.toString().trim().isNotEmpty) {
          return detail.toString().trim();
        }

        final dynamic errorCode = data['error_code'];

        if (errorCode != null && errorCode.toString().trim().isNotEmpty) {
          return errorCode.toString().trim();
        }
      }

      if (decoded is String && decoded.trim().isNotEmpty) {
        return decoded.trim();
      }
    } catch (_) {
      if (responseBody.trim().isNotEmpty) {
        return responseBody.trim();
      }
    }

    return currentLanguage == 'ne'
        ? 'केही गलत भयो। कृपया फेरि प्रयास गर्नुहोस्।'
        : 'Something went wrong. Please try again.';
  }
}
