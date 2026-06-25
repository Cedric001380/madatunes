import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import '../../services/remote_sync_service.dart';

class BroadcastScreen extends StatefulWidget {
  const BroadcastScreen({super.key});

  @override
  State<BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends State<BroadcastScreen> {
  final remoteSync = RemoteSyncService();
  final TextEditingController _codeController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Fond Orange Discret
          Positioned(
            top: -50, right: -50,
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.orange.withValues(alpha: 0.1)),
              child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: Container(color: Colors.transparent)),
            ),
          ),
          
          SafeArea(
            child: ValueListenableBuilder<String?>(
              valueListenable: remoteSync.sessionIdNotifier,
              builder: (context, sessionId, _) {
                return Column(
                  children: [
                    _buildTopBar(sessionId != null),
                    Expanded(
                      child: sessionId == null 
                        ? _buildChoiceScreen() 
                        : (remoteSync.isHost ? _buildHostScreen(sessionId) : _buildJoinerScreen(sessionId)),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(bool hasSession) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(25, 20, 25, 10),
      child: Row(
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("MADA SYNC", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.orange, letterSpacing: 4)),
              SizedBox(height: 4),
              Text("Live Collective", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
          const Spacer(),
          if (hasSession)
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
              onPressed: () => remoteSync.leaveSession(),
            ),
        ],
      ),
    );
  }

  Widget _buildChoiceScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        children: [
          const SizedBox(height: 50),
          Icon(Icons.wifi_tethering_rounded, size: 80, color: Colors.orange.withValues(alpha: 0.5)),
          const SizedBox(height: 30),
          const Text("Écoutez ensemble, où que vous soyez.", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.white54)),
          const SizedBox(height: 50),
          
          _buildActionButton(
            title: "DEVENIR DJ (HÔTE)",
            subtitle: "Diffusez votre musique locale",
            icon: Icons.settings_input_antenna,
            color: Colors.orange,
            onTap: () => remoteSync.createSession(),
          ),
          
          const SizedBox(height: 20),
          
          _buildActionButton(
            title: "REJOINDRE UN AMI",
            subtitle: "Écoutez en synchronisation",
            icon: Icons.group_add_rounded,
            color: Colors.white38,
            isOutlined: true,
            onTap: () => _showJoinDialog(),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap, bool isOutlined = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: isOutlined ? Colors.white.withValues(alpha: 0.03) : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: isOutlined ? Colors.white70 : color, size: 30),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isOutlined ? Colors.white : color, fontSize: 16)),
                  Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white24),
          ],
        ),
      ),
    );
  }

  Widget _buildHostScreen(String id) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text("CODE DE VOTRE SALON", style: TextStyle(color: Colors.white38, letterSpacing: 2)),
          const SizedBox(height: 15),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: id));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Code copié !")));
            },
            child: Text(id, style: const TextStyle(fontSize: 50, fontWeight: FontWeight.w900, color: Colors.orange, letterSpacing: 8)),
          ),
          const SizedBox(height: 40),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text("Partagez ce code avec vos amis. Tout ce que vous jouerez sur cet appareil sera synchronisé chez eux.", textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, height: 1.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinerScreen(String id) {
    return ValueListenableBuilder<Map?>(
      valueListenable: remoteSync.currentRemoteDataNotifier,
      builder: (context, data, _) {
        if (data == null) return const Center(child: CircularProgressIndicator(color: Colors.orange));
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.sync_rounded, color: Colors.orange, size: 60),
              const SizedBox(height: 30),
              Text("Synchronisé au salon #$id", style: const TextStyle(color: Colors.white38)),
              const SizedBox(height: 15),
              Text(data['title'] ?? 'En attente du DJ...', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
              Text(data['artist'] ?? '', style: const TextStyle(fontSize: 16, color: Colors.orange)),
            ],
          ),
        );
      },
    );
  }

  void _showJoinDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: const Text("Entrer le code", style: TextStyle(color: Colors.orange)),
        content: TextField(
          controller: _codeController,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white, fontSize: 32, letterSpacing: 5),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: "000000", hintStyle: TextStyle(color: Colors.white10)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("ANNULER")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () {
              remoteSync.joinSession(_codeController.text);
              Navigator.pop(context);
            }, 
            child: const Text("REJOINDRE", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
