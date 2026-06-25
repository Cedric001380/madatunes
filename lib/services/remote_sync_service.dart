import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'audio_service.dart';
import '../models/song_model.dart';
import 'search_service.dart';

class RemoteSyncService {
  static final RemoteSyncService _instance = RemoteSyncService._internal();
  factory RemoteSyncService() => _instance;
  RemoteSyncService._internal();

  MqttServerClient? _client;
  String? _currentSessionId;
  bool isHost = false;

  final ValueNotifier<String?> sessionIdNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<Map?> currentRemoteDataNotifier = ValueNotifier<Map?>(null);
  final ValueNotifier<bool> isConnectingNotifier = ValueNotifier<bool>(false);

  // 1. CONNEXION AU SERVEUR PUBLIC (GRATUIT)
  Future<bool> _connect() async {
    if (_client?.connectionStatus?.state == MqttConnectionState.connected) return true;

    final clientId = 'madatunes_${DateTime.now().millisecondsSinceEpoch}';
    _client = MqttServerClient('broker.hivemq.com', clientId);
    _client!.port = 1883;
    _client!.keepAlivePeriod = 20;
    _client!.onDisconnected = () => debugPrint("Déconnecté du serveur MQTT");

    try {
      await _client!.connect();
      return _client?.connectionStatus?.state == MqttConnectionState.connected;
    } catch (e) {
      debugPrint("Erreur connexion MQTT: $e");
      return false;
    }
  }

  // 🏠 CRÉER UN SALON
  Future<void> createSession() async {
    isConnectingNotifier.value = true;
    if (await _connect()) {
      _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
      isHost = true;
      sessionIdNotifier.value = _currentSessionId;
      _listenToTopic();
    }
    isConnectingNotifier.value = false;
  }

  // 🤝 REJOINDRE UN SALON
  Future<bool> joinSession(String id) async {
    isConnectingNotifier.value = true;
    if (await _connect()) {
      _currentSessionId = id;
      isHost = false;
      sessionIdNotifier.value = id;
      _listenToTopic();
      isConnectingNotifier.value = false;
      return true;
    }
    isConnectingNotifier.value = false;
    return false;
  }

  // 📡 ENVOYER LES DONNÉES (DJ -> AMI)
  void syncPlayback(Song song, int positionMs, bool isPlaying, List<Song> queue) {
    if (!isHost || _currentSessionId == null || _client?.connectionStatus?.state != MqttConnectionState.connected) return;

    final List<Map> queueData = queue.map((s) => {'title': s.title, 'artist': s.artist}).toList();

    final Map data = {
      'trackId': song.trackId,
      'title': song.title,
      'artist': song.artist,
      'url': song.url,
      'coverUrl': song.coverUrl,
      'positionMs': positionMs,
      'isPlaying': isPlaying,
      'queue': queueData,
    };

    final builder = MqttClientPayloadBuilder();
    builder.addString(json.encode(data));
    _client!.publishMessage('madatunes/session/$_currentSessionId', MqttQos.atMostOnce, builder.payload!);
  }

  // 👂 ÉCOUTER LES DONNÉES (AMI <- DJ)
  void _listenToTopic() {
    if (_currentSessionId == null || _client == null) return;

    _client!.subscribe('madatunes/session/$_currentSessionId', MqttQos.atMostOnce);
    
    _client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) async {
      if (isHost) return;

      final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
      final String pt = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
      final Map data = json.decode(pt);

      currentRemoteDataNotifier.value = data;
      final audioService = AudioService();

      // Logique de lecture automatique
      if (audioService.currentSongNotifier.value?.trackId != data['trackId']) {
        String songUrl = data['url'];
        if (!songUrl.startsWith('http')) {
          final results = await SearchService.searchOnline("${data['title']} ${data['artist']}");
          if (results.isNotEmpty) songUrl = results.first.url;
        }
        audioService.play(Song.create(trackId: data['trackId'].toString(), title: data['title'], artist: data['artist'], url: songUrl, coverUrl: data['coverUrl'] ?? '', isStream: true));
      }

      int remotePos = data['positionMs'] ?? 0;
      if ((remotePos - audioService.positionNotifier.value.inMilliseconds).abs() > 4000) {
        audioService.seek(Duration(milliseconds: remotePos));
      }

      if (data['isPlaying'] != audioService.isPlayingNotifier.value) {
        data['isPlaying'] ? audioService.resume() : audioService.pause();
      }
    });
  }

  void leaveSession() {
    _client?.disconnect();
    _currentSessionId = null;
    sessionIdNotifier.value = null;
    isHost = false;
    currentRemoteDataNotifier.value = null;
  }
}
