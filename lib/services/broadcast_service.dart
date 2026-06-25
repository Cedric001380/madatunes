import 'dart:io';
import 'dart:convert'; // Import requis pour utf8.encode et utf8.decode
import 'dart:typed_data'; // Import requis pour Uint8List
import 'package:flutter/material.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:nsd/nsd.dart';
import '../models/broadcast_model.dart';

class BroadcastService {
  static final BroadcastService _instance = BroadcastService._internal();
  factory BroadcastService() => _instance;
  BroadcastService._internal();

  HttpServer? _server;
  Registration? _registration;
  Discovery? _discovery;

  final ValueNotifier<bool> isBroadcastingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<List<BroadcastStation>> discoveredStationsNotifier =
  ValueNotifier<List<BroadcastStation>>([]);

  /// 📻 1. LE DIFFUSEUR
  Future<void> startLocalBroadcast(String stationName, String audioFilePath) async {
    if (isBroadcastingNotifier.value) return;

    try {
      final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
      if (interfaces.isEmpty) return;
      final localIp = interfaces.first.addresses.first.address;

      var handler = const Pipeline().addHandler((Request request) async {
        final file = File(audioFilePath);
        if (await file.exists()) {
          return Response.ok(
            file.openRead(),
            headers: {
              'Content-Type': 'audio/mpeg',
              'Accept-Ranges': 'bytes',
            },
          );
        }
        return Response.notFound('Aucun morceau disponible');
      });

      _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, 8080);

      // ✅ CORRECTION 1 : Convertir la String IP en Uint8List pour nsd
      final Uint8List ipBytes = Uint8List.fromList(utf8.encode(localIp));

      _registration = await register(Service(
        name: stationName,
        type: '_madatunes._tcp',
        port: 8080,
        txt: {'ip': ipBytes}, // Donnée correctement typée
      ));

      isBroadcastingNotifier.value = true;
      debugPrint("Station '$stationName' en direct sur http://$localIp:8080");
    } catch (e) {
      debugPrint("Échec du lancement de la diffusion : $e");
      stopLocalBroadcast();
    }
  }

  Future<void> stopLocalBroadcast() async {
    if (_registration != null) await unregister(_registration!);
    if (_server != null) await _server!.close(force: true);
    _server = null;
    _registration = null;
    isBroadcastingNotifier.value = false;
  }

  /// 🔍 2. LE RÉCEPTEUR
  Future<void> startScanning() async {
    discoveredStationsNotifier.value = [];

    _discovery = await startDiscovery('_madatunes._tcp');
    _discovery!.addListener(() {
      final List<BroadcastStation> updatedList = [];

      for (var service in _discovery!.services) {
        if (service.name != null) {
          // ✅ CORRECTION 2 : Décoder correctement le Uint8List en String IP
          String ip = service.host ?? '192.168.1.1';
          final txtIpData = service.txt?['ip'];

          if (txtIpData is Uint8List) {
            ip = utf8.decode(txtIpData);
          }

          updatedList.add(BroadcastStation(
            id: service.name!,
            name: service.name!,
            streamUrl: 'http://$ip:8080',
            hostIp: ip,
          ));
        }
      }
      discoveredStationsNotifier.value = updatedList;
    });
  }

  Future<void> stopScanning() async {
    if (_discovery != null) {
      await stopDiscovery(_discovery!);
      _discovery = null;
    }
  }
}