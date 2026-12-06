import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

/// Authenticated HTTP client wrapper for googleapis.
class _GoogleAuthClient extends http.BaseClient {
  _GoogleAuthClient(this._headers);
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }
}

/// Optional per-user Google Drive AppData backup & restore.
class DriveBackupService {
  DriveBackupService._();
  static final DriveBackupService instance = DriveBackupService._();

  static const String _backupFileName = 'register_backup_v1.json';
  static const String _serverClientId =
      '933359787194-gndm4ndomhgfcod1l01dnhqa0tpvaap5.apps.googleusercontent.com';
  static const List<String> _scopes = [drive.DriveApi.driveAppdataScope];

  bool _initialized = false;
  GoogleSignInAccount? currentUser;

  Future<void> init() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: _serverClientId);
    _initialized = true;
  }

  Future<GoogleSignInAccount?> signIn() async {
    await init();
    currentUser = await GoogleSignIn.instance.authenticate(
      scopeHint: _scopes,
    );
    return currentUser;
  }

  Future<void> signOut() async {
    await init();
    await GoogleSignIn.instance.signOut();
    currentUser = null;
  }

  Future<drive.DriveApi?> _getDriveApi() async {
    await init();
    final user = currentUser ??
        await GoogleSignIn.instance.attemptLightweightAuthentication();
    if (user == null) return null;
    currentUser = user;

    final auth = await user.authorizationClient.authorizationHeaders(
      _scopes,
      promptIfNecessary: true,
    );
    if (auth == null) return null;
    return drive.DriveApi(_GoogleAuthClient(auth));
  }

  Future<void> uploadBackup(String jsonPayload) async {
    final api = await _getDriveApi();
    if (api == null) {
      throw Exception('Please sign in with Google first.');
    }

    final bytes = utf8.encode(jsonPayload);
    final media = drive.Media(
      Stream<List<int>>.fromIterable([bytes]),
      bytes.length,
    );

    final existing = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      $fields: 'files(id, name)',
    );

    final fileMeta = drive.File()
      ..name = _backupFileName
      ..mimeType = 'application/json';

    final files = existing.files ?? [];
    if (files.isNotEmpty && files.first.id != null) {
      await api.files.update(fileMeta, files.first.id!, uploadMedia: media);
    } else {
      fileMeta.parents = ['appDataFolder'];
      await api.files.create(fileMeta, uploadMedia: media);
    }
  }

  Future<String?> downloadBackup() async {
    final api = await _getDriveApi();
    if (api == null) {
      throw Exception('Please sign in with Google first.');
    }

    final existing = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      $fields: 'files(id, name, modifiedTime)',
    );

    final files = existing.files ?? [];
    if (files.isEmpty || files.first.id == null) {
      return null;
    }

    final response = await api.files.get(
      files.first.id!,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final chunks = <int>[];
    await for (final chunk in response.stream) {
      chunks.addAll(chunk);
    }
    return utf8.decode(chunks);
  }
}
