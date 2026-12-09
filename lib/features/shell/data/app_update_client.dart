import 'dart:convert';

import 'package:http/http.dart' as http;

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.minBuild,
    required this.latestBuild,
    this.message,
    this.storeUrl,
  });

  final int minBuild;
  final int latestBuild;
  final String? message;
  final String? storeUrl;

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) => AppUpdateInfo(
    minBuild: json['minBuild'] as int,
    latestBuild: json['latestBuild'] as int,
    message: json['message'] as String?,
    storeUrl: json['storeUrl'] as String?,
  );
}

abstract interface class AppUpdateClient {
  Future<AppUpdateInfo> fetch();
}

class HttpAppUpdateClient implements AppUpdateClient {
  HttpAppUpdateClient({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  Future<AppUpdateInfo> fetch() async {
    final base = Uri.parse(baseUrl);
    final response = await _client.get(
      base.resolve('/v1/config'),
      headers: {'X-App-Build': appBuild},
    );
    if (response.statusCode != 200 && response.statusCode != 426) {
      throw StateError('Update check failed');
    }
    return AppUpdateInfo.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}

const appBuild = String.fromEnvironment(
  'FLUTTER_BUILD_NUMBER',
  defaultValue: '1',
);
