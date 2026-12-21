import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:rive/rive.dart' as rive;

import '../../core/network/api_client.dart';
import '../onboarding/components/coach_mascot.dart';
import '../onboarding/components/onboarding_coach.dart';
import 'mochi_flavour.dart';

class MochiLook {
  final String version, outfit, workoutAura;
  final Set<String> owned;
  const MochiLook(this.version, this.outfit, this.workoutAura, this.owned);
  factory MochiLook.fromJson(Map j) => MochiLook(
        j['version'] as String,
        j['outfit'] as String,
        j['workoutAura'] as String,
        (j['owned'] as List).whereType<String>().toSet(),
      );

  /// What Mochi wears before the server sends a look: the free outfit.
  static const starter =
      MochiLook('v1', 'track-club', 'pearl-power', <String>{});

  String path(String flavour, {bool workout = false}) =>
      '/api/mochi/wardrobe/$version/$outfit/${workout ? workoutAura : "idle"}/${flavour.toUpperCase()}';
}

// Public art only. No authentication tokens or account state in disk keys.
class MochiArt {
  static final _pending = <String, Future<ByteData>>{};
  static Future<ByteData> load(String path) => _pending.putIfAbsent(
        path,
        () => _load(path).whenComplete(() {
          _pending.remove(path);
        }),
      );

  static Future<ByteData> _load(String path) async {
    if (path == '/api/mochi/wardrobe/v1/track-club/idle/PEACH') {
      return rootBundle.load('assets/mochi/track-club.riv');
    }
    final parts = Uri.parse(path).pathSegments;
    if (parts.length == 7 &&
        parts[3] == 'v1' &&
        (parts[5] == 'idle' || parts[4] == 'track-club')) {
      final filename = parts.skip(3).join('_');
      try {
        return await rootBundle.load('assets/mochi/try_on/$filename.riv');
      } on FlutterError {
        // New catalogue entries can arrive before the next app release.
      }
    }
    final cache = DefaultCacheManager();
    try {
      final file = await cache.getFileFromCache(path);
      if (file != null && await file.file.exists()) {
        return ByteData.sublistView(await file.file.readAsBytes());
      }
    } catch (_) {
      // A cache eviction can race the read. Fall through to the server.
    }
    final response = await ApiClient.shared.client.get<List<int>>(path,
        options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(seconds: 8)));
    final data = Uint8List.fromList(response.data!);
    if (data.length < 8 || String.fromCharCodes(data.take(4)) != 'RIVE') {
      throw const FormatException('Invalid animation');
    }
    try {
      await cache.putFile(path, data,
          fileExtension: 'riv', maxAge: const Duration(days: 30));
    } catch (_) {
      // A full disk should not block playback.
    }
    return ByteData.sublistView(data);
  }

  static Future<void> warm(String path) async {
    try {
      await load(path);
    } catch (_) {/* Retry on display. */}
  }
}

class MochiOutfit extends StatefulWidget {
  final String path;
  final Widget fallback;
  final double size;
  const MochiOutfit(
      {super.key,
      required this.path,
      required this.fallback,
      required this.size});
  @override
  State<MochiOutfit> createState() => _MochiOutfitState();
}

class _MochiOutfitState extends State<MochiOutfit> {
  rive.Artboard? _board;
  rive.SimpleAnimation? _motion;
  int _generation = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MochiOutfit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    _motion?.dispose();
    _motion = null;
    _board = null;
    _failed = false;
    try {
      final bytes = await MochiArt.load(widget.path);
      if (!mounted || generation != _generation || !OnboardingCoach.liveMotion) {
        return;
      }
      await rive.RiveFile.initialize();
      final file = rive.RiveFile.import(bytes);
      if (!mounted || generation != _generation) return;
      final board = file.mainArtboard;
      final controller = rive.SimpleAnimation(board.animations.first.name);
      board.addController(controller);
      setState(() {
        _board = board;
        _motion = controller;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _motion?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final board = _board;
    final motion = _motion;
    final play = TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (motion != null && motion.isActive != play) motion.isActive = play;
    return SizedBox.square(
        dimension: widget.size,
        child: board != null
            ? RepaintBoundary(
                child: rive.Rive(artboard: board, fit: BoxFit.contain))
            : _failed
                ? widget.fallback
                : Center(child: widget.fallback));
  }
}

/// Mochi full body in its outfit, standing still unless the outfit animates.
/// Before the server sends a look it wears the free Track Club outfit.
/// While the animation loads, or if it can't, the outfit's still picture
/// shows (it is drawn in Peach, so other colours fall back to [fallback]).
class MochiFullBody extends StatelessWidget {
  final MochiLook? look;
  final MochiFlavour flavour;
  final double size;
  final CoachMood mood;
  const MochiFullBody(
      {super.key,
      required this.look,
      required this.flavour,
      required this.size,
      this.mood = CoachMood.cheer});

  @override
  Widget build(BuildContext context) {
    final l = look ?? MochiLook.starter;
    final blob = CoachMascot(size: size * .8, mood: mood, flavour: flavour);
    final still = flavour == MochiFlavour.peach
        ? Image.asset('assets/mochi/${l.outfit}.webp',
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => blob)
        : blob;
    return MochiOutfit(path: l.path(flavour.name), size: size, fallback: still);
  }
}
