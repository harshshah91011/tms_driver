import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import 'api.dart';

class PendingCommand {
  PendingCommand(this.path, this.body, {this.photoPath, this.signaturePath, this.error});
  final String path;
  final Map<String, dynamic> body;
  final String? photoPath;
  final String? signaturePath;
  String? error;

  Map<String, dynamic> toJson() => {'path': path, 'body': body, 'photoPath': photoPath, 'signaturePath': signaturePath, 'error': error};
  factory PendingCommand.fromJson(Map<String, dynamic> value) => PendingCommand(
    value['path'] as String, Map<String, dynamic>.from(value['body'] as Map),
    photoPath: value['photoPath'] as String?, signaturePath: value['signaturePath'] as String?, error: value['error'] as String?);
}

class OfflineQueue {
  OfflineQueue(this.api);
  final DriverApi api;
  static const _key = 'pendingCommands';
  static const _uuid = Uuid();
  final List<PendingCommand> pending = [];

  Future<void> restore() async {
    final raw = await api.storage.read(key: _key);
    pending.clear();
    if (raw != null) {
      pending.addAll((jsonDecode(raw) as List).map((item) => PendingCommand.fromJson(Map<String, dynamic>.from(item as Map))));
    }
  }

  Future<void> _save() => api.storage.write(key: _key, value: jsonEncode(pending));

  Future<void> enqueue(String path, Map<String, dynamic> body) async {
    pending.add(PendingCommand(path, {'requestId': _uuid.v4(), ...body}));
    await _save();
  }

  Future<bool> submit(String path, Map<String, dynamic> body, {String? photoPath, String? signaturePath}) async {
    final command = PendingCommand(path, {'requestId': _uuid.v4(), ...body}, photoPath: photoPath, signaturePath: signaturePath);
    try {
      await _send(command);
      if (photoPath != null) { try { await File(photoPath).delete(); } catch (_) {} }
      if (signaturePath != null) { try { await File(signaturePath).delete(); } catch (_) {} }
      return true;
    } on SocketException {
      pending.add(command); await _save(); return false;
    } on HttpException {
      pending.add(command); await _save(); return false;
    } on http.ClientException {
      pending.add(command); await _save(); return false;
    } on TimeoutException {
      pending.add(command); await _save(); return false;
    }
  }

  Future<void> sync() async {
    for (final command in List<PendingCommand>.from(pending)) {
      if (command.error != null) continue;
      try {
        await _send(command);
        pending.remove(command);
        if (command.photoPath != null) { try { await File(command.photoPath!).delete(); } catch (_) {} }
        if (command.signaturePath != null) { try { await File(command.signaturePath!).delete(); } catch (_) {} }
        await _save();
      } on SocketException { break; }
      on HttpException { break; }
      on http.ClientException { break; }
      on TimeoutException { break; }
      on ApiFailure catch (error) {
        command.error = error.message;
        await _save();
      }
    }
  }

  Future<void> retryFailures() async {
    for (final command in pending) { command.error = null; }
    await _save();
    await sync();
  }

  Future<void> remove(PendingCommand command) async {
    pending.remove(command);
    if (command.photoPath != null) {
      try { await File(command.photoPath!).delete(); } catch (_) {}
    }
    if (command.signaturePath != null) {
      try { await File(command.signaturePath!).delete(); } catch (_) {}
    }
    await _save();
  }

  Future<void> clear() async {
    for (final command in pending) {
      if (command.photoPath != null) {
        try { await File(command.photoPath!).delete(); } catch (_) {}
      }
      if (command.signaturePath != null) {
        try { await File(command.signaturePath!).delete(); } catch (_) {}
      }
    }
    pending.clear();
    await api.storage.delete(key: _key);
  }

  Future<void> _send(PendingCommand command) async {
    final body = Map<String, dynamic>.from(command.body);
    if (command.photoPath != null) {
      body['photoBase64'] = base64Encode(await File(command.photoPath!).readAsBytes());
    }
    if (command.signaturePath != null) {
      body['signatureBase64'] = base64Encode(await File(command.signaturePath!).readAsBytes());
    }
    await api.post(command.path, body);
  }
}
