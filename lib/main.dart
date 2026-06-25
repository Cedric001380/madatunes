import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'services/audio_service.dart';
import 'services/storage_service.dart';
import 'views/main_navigation.dart';

void main() async {
  // S'assurer que les liaisons Flutter sont prêtes
  WidgetsFlutterBinding.ensureInitialized();

  // INITIALISATION DU BACKGROUND SERVICE
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.ryanheise.bg_demo.channel.audio',
    androidNotificationChannelName: 'MadaTunes Playback',
    androidNotificationOngoing: true,
  );

  // Initialisation de la base de données Isar
  await StorageService().init();
  
  // Initialisation du service audio
  AudioService().init();

  // ✅ Demande des autorisations et scan immédiat des fichiers
  await _initializeData();

  runApp(const MadaTunesApp());
}

// ✅ Nouvelle fonction d'initialisation propre
Future<void> _initializeData() async {
  // 1. Demander les permissions
  bool granted = await requestMusicPermission();
  
  if (granted) {
    // 2. Lancer le scan en arrière-plan (sans bloquer l'affichage si on veut, 
    // mais ici on attend un peu pour que l'utilisateur voie ses sons au démarrage)
    await StorageService().scanLocalSongs();
  }
}

// ✅ Fonction de gestion des permissions mise à jour
Future<bool> requestMusicPermission() async {
  // Sur Android 13+ on utilise Permission.audio
  var status = await Permission.audio.request();

  if (status.isPermanentlyDenied) {
    openAppSettings();
    return false;
  }

  // Si on est sur une version plus ancienne d'Android
  if (!status.isGranted) {
    status = await Permission.storage.request();
  }

  return status.isGranted;
}

class MadaTunesApp extends StatelessWidget {
  const MadaTunesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MadaTunes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark, // Ambiance sombre moderne (Midnight Mada)
        scaffoldBackgroundColor: Colors.black,
        primaryColor: Colors.orange,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          elevation: 0,
        ),
      ),
      home: const MainNavigation(), // Lance la navigation par onglets
    );
  }
}