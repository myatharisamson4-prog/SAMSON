import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';

import 'audio_handler.dart';
import 'screens/zelvio_home_screen.dart';

import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:on_audio_query/on_audio_query.dart';

SamsonAudioHandler? audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Permission.notification.request().timeout(const Duration(seconds: 3));
    debugPrint("ZELVIO: notification permission handled");
  } catch (e, st) {
    debugPrint("ZELVIO: notification permission error: $e");
    debugPrintStack(stackTrace: st);
  }

  try {
    debugPrint("ZELVIO: starting AudioService.init");
    audioHandler = await AudioService.init(
      builder: () => SamsonAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.zelvio.music.audio',
        androidNotificationChannelName: 'ZELVIO Music',
        androidNotificationOngoing: true,
        artDownscaleWidth: 512,
        artDownscaleHeight: 512,
        preloadArtwork: true,
      ),
    );
    debugPrint("ZELVIO: AudioService.init completed");
  } catch (e, st) {
    debugPrint("ZELVIO: AudioService.init failed: $e");
    debugPrintStack(stackTrace: st);
    audioHandler = SamsonAudioHandler();
  }

  runApp(const ZELVIOApp());
}

class ZELVIOApp extends StatelessWidget {
  const ZELVIOApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ZELVIO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101010),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1DB954),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const MusicHomePage(),
    );
  }
}

class MusicHomePage extends StatefulWidget {
  const MusicHomePage({super.key});

  @override
  State<MusicHomePage> createState() => _MusicHomePageState();
}

class _MusicHomePageState extends State<MusicHomePage> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  AudioPlayer get _player => audioHandler?.player ?? AudioPlayer();
  final TextEditingController _searchController = TextEditingController();

  List<SongModel> _songs = [];
  int _currentIndex = -1;
  bool _loading = true;
  bool _hasPermission = false;
  String _search = '';

  List<SongModel> get _filteredSongs {
    if (_search.trim().isEmpty) return _songs;

    final query = _search.toLowerCase();
    return _songs.where((song) {
      return song.title.toLowerCase().contains(query) ||
          (song.artist ?? '').toLowerCase().contains(query) ||
          (song.album ?? '').toLowerCase().contains(query);
    }).toList();
  }

  SongModel? get _currentSong {
    if (_currentIndex < 0 || _currentIndex >= _songs.length) return null;
    return _songs[_currentIndex];
  }

  @override
  void initState() {
    super.initState();
    audioHandler!.onNext = _playNext;
    audioHandler!.onPrevious = _playPrevious;
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    setState(() => _loading = true);

    try {
      bool permission = await _audioQuery.permissionsStatus();

      if (!permission) {
        permission = await _audioQuery.permissionsRequest();
      }

      if (!permission) {
        if (mounted) {
          setState(() {
            _hasPermission = false;
            _loading = false;
          });
        }
        return;
      }

      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      if (!mounted) return;

      setState(() {
        _songs = songs.where((song) => song.uri != null).toList();
        _hasPermission = true;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('Could not load music: $error');
    }
  }

  Future<void> _playSong(int index) async {
    if (index < 0 || index >= _songs.length) return;

    final song = _songs[index];
    if (song.uri == null) return;

    try {
      await audioHandler!.loadAndPlay(
        uri: Uri.parse(song.uri!),
        title: song.title,
        artist: song.artist ?? 'Unknown artist',
        album: song.album ?? '',
      );

      if (mounted) {
        setState(() => _currentIndex = index);
      }
    } catch (error) {
      _showMessage('Unable to play this song.');
    }
  }

  Future<void> _togglePlayback() async {
    if (_player.playing) {
      await _player.pause();
    } else if (_currentSong != null) {
      await _player.play();
    } else if (_songs.isNotEmpty) {
      await _playSong(0);
    }
  }

  Future<void> _playNext() async {
    if (_songs.isEmpty) return;
    final next = (_currentIndex + 1) % _songs.length;
    await _playSong(next);
  }

  Future<void> _playPrevious() async {
    if (_songs.isEmpty) return;
    final previous = _currentIndex <= 0 ? _songs.length - 1 : _currentIndex - 1;
    await _playSong(previous);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDuration(int? milliseconds) {
    if (milliseconds == null || milliseconds <= 0) return '--:--';
    final duration = Duration(milliseconds: milliseconds);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ZelvioHomeScreen(
      songs: _songs,
      currentIndex: _currentIndex,
      loading: _loading,
      hasPermission: _hasPermission,
      player: _player,
      onPlaySong: _playSong,
      onNext: _playNext,
      onPrevious: _playPrevious,
      onTogglePlayback: _togglePlayback,
      onRefresh: _loadSongs,
    );
  }

  Widget _buildMiniPlayer() {
    final song = _currentSong!;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF282828),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              QueryArtworkWidget(
                id: song.id,
                type: ArtworkType.AUDIO,
                artworkWidth: 45,
                artworkHeight: 45,
                nullArtworkWidget: const SizedBox(
                  width: 45,
                  height: 45,
                  child: Icon(Icons.music_note, color: Color(0xFF1DB954)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      song.artist ?? 'Unknown artist',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _playPrevious,
                icon: const Icon(Icons.skip_previous),
              ),
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return IconButton(
                    onPressed: _togglePlayback,
                    icon: Icon(
                      playing ? Icons.pause : Icons.play_arrow,
                      size: 32,
                      color: const Color(0xFF1DB954),
                    ),
                  );
                },
              ),
              IconButton(
                onPressed: _playNext,
                icon: const Icon(Icons.skip_next),
              ),
            ],
          ),
          StreamBuilder<Duration>(
            stream: _player.positionStream,
            builder: (context, snapshot) {
              final position = snapshot.data ?? Duration.zero;
              final total = _player.duration ?? Duration.zero;
              final max = total.inMilliseconds.toDouble();
              final value = position.inMilliseconds.toDouble().clamp(
                0.0,
                max > 0 ? max : 1.0,
              );

              return Slider(
                min: 0,
                max: max > 0 ? max : 1,
                value: value,
                activeColor: const Color(0xFF1DB954),
                onChanged: (newValue) {
                  _player.seek(Duration(milliseconds: newValue.round()));
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PermissionMessage extends StatelessWidget {
  const _PermissionMessage({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.folder_open, size: 56, color: Colors.white54),
            const SizedBox(height: 16),
            const Text(
              'ZELVIO needs permission to access music on your phone.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Grant Permission'),
            ),
          ],
        ),
      ),
    );
  }
}
