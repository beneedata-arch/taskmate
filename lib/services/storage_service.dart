import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Reference to an uploaded file, saved inside the Firestore task document.
class Attachment {
  const Attachment({
    required this.url,
    required this.path,
    required this.name,
  });

  final String url;
  final String path;
  final String name;
}

/// Uploads optional task attachments to Firebase Cloud Storage, with an
/// automatic Firestore data-URI fallback (up to 700 KB) when Cloud Storage
/// is not enabled on the Firebase project.
class StorageService {
  StorageService({FirebaseStorage? storage, FirebaseAuth? auth})
      : _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  /// Maximum file size accepted by the app (and by storage.rules).
  static const int maxBytes = 5 * 1024 * 1024;

  /// Maximum file size that can be embedded directly in Firestore if Cloud
  /// Storage is not enabled on the project.
  static const int maxInlineFirestoreBytes = 700 * 1024;

  /// File types accepted by the app (and by storage.rules).
  static const List<String> allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'pdf',
    'doc',
    'docx',
    'txt',
  ];

  static const Map<String, String> _mimeTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'txt': 'text/plain',
  };

  static String _extensionOf(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return '';
    return fileName.substring(dot + 1).toLowerCase();
  }

  static bool isAllowedFileName(String fileName) =>
      allowedExtensions.contains(_extensionOf(fileName));

  Future<Attachment> upload({
    required String taskId,
    File? file,
    Uint8List? bytes,
    required String fileName,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('You must be signed in to upload files.');
    }
    final extension = _extensionOf(fileName);
    final mime = _mimeTypes[extension];
    if (mime == null) {
      throw ArgumentError('This file type is not supported.');
    }
    if (bytes == null && file == null) {
      throw ArgumentError('No file data provided.');
    }

    final fileBytes = bytes ?? await file!.readAsBytes();
    if (fileBytes.length > maxBytes) {
      throw ArgumentError('File is larger than 5 MB.');
    }

    try {
      _storage.setMaxUploadRetryTime(const Duration(seconds: 5));
      _storage.setMaxOperationRetryTime(const Duration(seconds: 5));
    } catch (_) {}

    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = 'attachments/$uid/$taskId/$safeName';
    final ref = _storage.ref(path);
    final metadata = SettableMetadata(contentType: mime);
    final uploadTask = bytes != null
        ? ref.putData(bytes, metadata)
        : ref.putFile(file!, metadata);

    try {
      await uploadTask.timeout(const Duration(seconds: 8));
      final url =
          await ref.getDownloadURL().timeout(const Duration(seconds: 6));
      return Attachment(url: url, path: path, name: fileName);
    } catch (e) {
      try {
        await uploadTask.cancel();
      } catch (_) {}

      // Fallback: if Firebase Storage is not set up on this project yet,
      // store small attachments directly in the Firestore task document.
      if (fileBytes.length <= maxInlineFirestoreBytes) {
        final encoded = base64Encode(fileBytes);
        return Attachment(
          url: 'data:$mime;base64,$encoded',
          path: '',
          name: fileName,
        );
      }

      if (e is FirebaseException) {
        throw StateError(
          'Firebase Storage is not available (${e.code}). Enable Storage in Firebase Console or attach a file under 700 KB.',
        );
      }
      throw StateError(
        'Upload timed out. Enable Storage in Firebase Console or attach a file under 700 KB.',
      );
    }
  }

  /// Best-effort delete; a missing file is not an error.
  Future<void> delete(String path) async {
    if (path.isEmpty) return;
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }
}
