import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';

const Color bg = Color(0xFF0B0D0C);
const Color panel = Color(0xFF151917);
const Color green = Color(0xFF1DB954);
const Color brightGreen = Color(0xFF53E076);
const Color muted = Color(0xFF929B95);

class ZelvioHomeScreen extends StatefulWidget {
  final List<SongModel> songs;
  final int currentIndex;
  final bool loading;
  final bool hasPermission;
  final AudioPlayer player;
  final Future<void> Function(int) onPlaySong;
  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;
  final Future<void> Function() onTogglePlayback;
  final Future<void> Function() onRefresh;

  const ZelvioHomeScreen({
    super.key,
    required this.songs,
    required this.currentIndex,
    required this.loading,
    required this.hasPermission,
    required this.player,
    required this.onPlaySong,
    required this.onNext,
    required this.onPrevious,
    required this.onTogglePlayback,
    required this.onRefresh,
  });

  @override
  State<ZelvioHomeScreen> createState() => _ZelvioHomeScreenState();
}

class _ZelvioHomeScreenState extends State<ZelvioHomeScreen> {
  int _tab = 0;
  String _libraryTab = 'Songs';
  String _search = '';
  final TextEditingController _searchController = TextEditingController();

  SongModel? get currentSong {
    if (widget.currentIndex < 0 ||
        widget.currentIndex >= widget.songs.length) return null;
    return widget.songs[widget.currentIndex];
  }

  List<SongModel> get filteredSongs {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return widget.songs;
    return widget.songs.where((s) =>
      s.title.toLowerCase().contains(q) ||
      (s.artist ?? '').toLowerCase().contains(q) ||
      (s.album ?? '').toLowerCase().contains(q)
    ).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  _homePage(),
                  _searchPage(),
                  _libraryPage(),
                ],
              ),
            ),
            if (currentSong != null) _miniPlayer(),
            _bottomNavigation(),
          ],
        ),
      ),
    );
  }

  Widget _homePage() {
    return RefreshIndicator(
      color: green,
      backgroundColor: panel,
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Row(
            children: [
              const Icon(Icons.graphic_eq, color: brightGreen, size: 34),
              const SizedBox(width: 12),
              const Text('ZELVIO',
                style: TextStyle(color: Colors.white, fontSize: 21,
                  letterSpacing: 3, fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.refresh, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 30),
          const Text('YOUR SOUND. YOUR WORLD.',
            style: TextStyle(color: brightGreen, fontSize: 11,
              letterSpacing: 2, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
          const Text('Good music,\ngood mood.',
            style: TextStyle(color: Colors.white, fontSize: 35,
              height: 1.12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 24),
          _searchShortcut(),
          const SizedBox(height: 28),
          _sectionTitle('Your collection', 'ON YOUR DEVICE'),
          const SizedBox(height: 14),
          Row(children: [
            _statCard(Icons.music_note, '${widget.songs.length}', 'Tracks'),
            const SizedBox(width: 12),
            _statCard(Icons.album, '${widget.songs.map((s) => s.album).where((a) => a != null && a.isNotEmpty).toSet().length}', 'Albums'),
          ]),
          const SizedBox(height: 28),
          _sectionTitle('Your music', 'LOCAL LIBRARY'),
          const SizedBox(height: 12),
          if (widget.loading)
            const Center(child: Padding(
              padding: EdgeInsets.all(28),
              child: CircularProgressIndicator(color: green),
            ))
          else if (!widget.hasPermission)
            _emptyMessage(Icons.folder_off, 'Music access needed',
              'Allow audio access to see songs stored on your phone.')
          else if (widget.songs.isEmpty)
            _emptyMessage(Icons.library_music, 'Your library is waiting',
              'Add music to your device and refresh your library.')
          else
            ...widget.songs.take(12).map((song) =>
              _songTile(song, widget.songs.indexOf(song))),
        ],
      ),
    );
  }

  Widget _searchShortcut() {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _tab = 1),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(children: [
          Icon(Icons.search, color: muted),
          SizedBox(width: 12),
          Text('Search songs, artists, albums',
            style: TextStyle(color: muted)),
        ]),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Row(children: [
      Expanded(child: Text(title,
        style: const TextStyle(color: Colors.white, fontSize: 20,
          fontWeight: FontWeight.bold))),
      Text(subtitle, style: const TextStyle(color: muted,
        fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _statCard(IconData icon, String count, String label) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: panel,
        borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Icon(icon, color: brightGreen, size: 25),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(count, style: const TextStyle(color: Colors.white,
            fontSize: 20, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: muted, fontSize: 12)),
        ]),
      ]),
    ));
  }

  Widget _searchPage() {
    final songs = filteredSongs;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const Text('Discover', style: TextStyle(color: Colors.white,
          fontSize: 32, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Find something you love.',
          style: TextStyle(color: muted)),
        const SizedBox(height: 24),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _search = value),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Songs, artists, albums...',
            hintStyle: const TextStyle(color: muted),
            prefixIcon: const Icon(Icons.search, color: brightGreen),
            suffixIcon: _search.isEmpty ? null : IconButton(
              onPressed: () {
                _searchController.clear();
                setState(() => _search = '');
              },
              icon: const Icon(Icons.close, color: muted),
            ),
            filled: true,
            fillColor: panel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 25),
        _sectionTitle('Your music', 'SEARCH RESULTS'),
        const SizedBox(height: 12),
        if (songs.isEmpty)
          _emptyMessage(Icons.search_off, 'No matches found',
            'Try another song, artist or album name.')
        else
          ...songs.map((song) =>
            _songTile(song, widget.songs.indexOf(song))),
      ],
    );
  }

  Widget _libraryPage() {
    final albums = <String, SongModel>{};
    final artists = <String, SongModel>{};

    for (final song in widget.songs) {
      final album = song.album ?? '';
      final artist = song.artist ?? '';
      if (album.isNotEmpty) albums.putIfAbsent(album, () => song);
      if (artist.isNotEmpty) artists.putIfAbsent(artist, () => song);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const Text('Your Library', style: TextStyle(color: Colors.white,
          fontSize: 32, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text('${widget.songs.length} tracks on this device',
          style: const TextStyle(color: muted)),
        const SizedBox(height: 24),
        Wrap(spacing: 9, children: ['Songs', 'Albums', 'Artists'].map((tab) {
          final selected = _libraryTab == tab;
          return ChoiceChip(
            label: Text(tab),
            selected: selected,
            onSelected: (_) => setState(() => _libraryTab = tab),
            selectedColor: green,
            backgroundColor: panel,
            labelStyle: TextStyle(
              color: selected ? Colors.black : Colors.white,
              fontWeight: FontWeight.w600),
            side: BorderSide.none,
          );
        }).toList()),
        const SizedBox(height: 18),
        if (_libraryTab == 'Songs')
          ...widget.songs.asMap().entries.map((entry) =>
            _songTile(entry.value, entry.key))
        else if (_libraryTab == 'Albums')
          ...albums.entries.map((entry) => _collectionTile(
            entry.value, entry.key,
            () => _openCollection(entry.key, 'album')))
        else
          ...artists.entries.map((entry) => _collectionTile(
            entry.value, entry.key,
            () => _openCollection(entry.key, 'artist'))),
        if (widget.songs.isEmpty)
          _emptyMessage(Icons.library_music, 'Nothing here yet',
            'Your device music will appear here.'),
      ],
    );
  }

  Widget _songTile(SongModel song, int index) {
    final selected = index == widget.currentIndex;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 3),
      onTap: () => widget.onPlaySong(index),
      leading: _artwork(song, 52),
      title: Text(song.title, maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: selected ? brightGreen : Colors.white,
          fontWeight: FontWeight.w600)),
      subtitle: Text(song.artist ?? 'Unknown artist',
        maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: muted, fontSize: 12)),
      trailing: Icon(
        selected ? Icons.graphic_eq : Icons.play_circle_outline,
        color: selected ? brightGreen : muted),
    );
  }

  Widget _collectionTile(
    SongModel song, String name, VoidCallback onTap) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      onTap: onTap,
      leading: _artwork(song, 52),
      title: Text(name, maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white,
          fontWeight: FontWeight.w600)),
      subtitle: Text(song.artist ?? 'Local collection',
        style: const TextStyle(color: muted, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: brightGreen),
    );
  }

  Widget _artwork(SongModel song, double size) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: QueryArtworkWidget(
        id: song.id,
        type: ArtworkType.AUDIO,
        artworkWidth: size,
        artworkHeight: size,
        artworkFit: BoxFit.cover,
        nullArtworkWidget: Container(
          width: size,
          height: size,
          color: const Color(0xFF1B3325),
          child: const Icon(Icons.music_note,
            color: brightGreen, size: 26),
        ),
      ),
    );
  }

  Widget _emptyMessage(
    IconData icon, String title, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 35),
      child: Column(children: [
        Icon(icon, color: green, size: 42),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(color: Colors.white,
          fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 6),
        Text(message, textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 13)),
      ]),
    );
  }

  Widget _miniPlayer() {
    final song = currentSong!;
    return InkWell(
      onTap: _openNowPlaying,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 5, 10, 8),
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFF1A241D),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: green.withValues(alpha: 0.22)),
        ),
        child: Row(children: [
          _artwork(song, 43),
          const SizedBox(width: 11),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(song.title, maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white,
                  fontWeight: FontWeight.w600, fontSize: 13)),
              Text(song.artist ?? 'Unknown artist', maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 11)),
            ],
          )),
          IconButton(
            onPressed: widget.onPrevious,
            icon: const Icon(Icons.skip_previous, color: Colors.white)),
          StreamBuilder<PlayerState>(
            stream: widget.player.playerStateStream,
            builder: (context, snapshot) {
              final playing = snapshot.data?.playing ?? false;
              return IconButton(
                onPressed: widget.onTogglePlayback,
                icon: Icon(
                  playing ? Icons.pause : Icons.play_arrow,
                  color: brightGreen, size: 30));
            },
          ),
          IconButton(
            onPressed: widget.onNext,
            icon: const Icon(Icons.skip_next, color: Colors.white)),
        ]),
      ),
    );
  }

  Widget _bottomNavigation() {
    return NavigationBar(
      height: 66,
      backgroundColor: const Color(0xFF101311),
      indicatorColor: green.withValues(alpha: 0.18),
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home, color: brightGreen),
          label: 'Home'),
        NavigationDestination(
          icon: Icon(Icons.search),
          selectedIcon: Icon(Icons.search, color: brightGreen),
          label: 'Search'),
        NavigationDestination(
          icon: Icon(Icons.library_music_outlined),
          selectedIcon: Icon(Icons.library_music, color: brightGreen),
          label: 'Library'),
      ],
    );
  }

  void _openCollection(String name, String type) {
    final matches = widget.songs.where((song) =>
      type == 'album' ? song.album == name : song.artist == name
    ).toList();

    Navigator.push(context, MaterialPageRoute(
      builder: (_) => CollectionPage(
        title: name,
        songs: matches,
        onPlaySong: (song) =>
          widget.onPlaySong(widget.songs.indexOf(song)),
      ),
    ));
  }

  void _openNowPlaying() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => NowPlayingPage(
        songs: widget.songs,
        initialIndex: widget.currentIndex,
        player: widget.player,
        onPlaySong: widget.onPlaySong,
        onNext: widget.onNext,
        onPrevious: widget.onPrevious,
      ),
    ));
  }
}

class CollectionPage extends StatelessWidget {
  final String title;
  final List<SongModel> songs;
  final Future<void> Function(SongModel) onPlaySong;

  const CollectionPage({
    super.key,
    required this.title,
    required this.songs,
    required this.onPlaySong,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            height: 175,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [Color(0xFF174B2C), Color(0xFF101A13)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.graphic_eq,
              color: brightGreen, size: 70),
          ),
          const SizedBox(height: 18),
          Text('${songs.length} tracks',
            style: const TextStyle(color: muted)),
          const SizedBox(height: 12),
          ...songs.map((song) => ListTile(
            onTap: () => onPlaySong(song),
            leading: QueryArtworkWidget(
              id: song.id,
              type: ArtworkType.AUDIO,
              artworkWidth: 48,
              artworkHeight: 48,
              nullArtworkWidget: const Icon(Icons.music_note,
                color: brightGreen),
            ),
            title: Text(song.title,
              style: const TextStyle(color: Colors.white)),
            subtitle: Text(song.artist ?? 'Unknown artist',
              style: const TextStyle(color: muted)),
            trailing: const Icon(Icons.play_arrow,
              color: brightGreen),
          )),
        ],
      ),
    );
  }
}

class NowPlayingPage extends StatefulWidget {
  final List<SongModel> songs;
  final int initialIndex;
  final AudioPlayer player;
  final Future<void> Function(int) onPlaySong;
  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;

  const NowPlayingPage({
    super.key,
    required this.songs,
    required this.initialIndex,
    required this.player,
    required this.onPlaySong,
    required this.onNext,
    required this.onPrevious,
  });

  @override
  State<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends State<NowPlayingPage> {
  late int _index;
  bool _shuffle = false;
  LoopMode _loopMode = LoopMode.off;

  SongModel get song => widget.songs[_index];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _shuffle = widget.player.shuffleModeEnabled;
    _loopMode = widget.player.loopMode;
  }

  Future<void> _next() async {
    if (widget.songs.isEmpty) return;
    final next = (_index + 1) % widget.songs.length;
    await widget.onNext();
    if (mounted) setState(() => _index = next);
  }

  Future<void> _previous() async {
    if (widget.songs.isEmpty) return;
    final previous =
        (_index - 1 + widget.songs.length) % widget.songs.length;
    await widget.onPrevious();
    if (mounted) setState(() => _index = previous);
  }

  Future<void> _toggleShuffle() async {
    final value = !_shuffle;
    await widget.player.setShuffleModeEnabled(value);
    if (mounted) setState(() => _shuffle = value);
  }

  Future<void> _toggleRepeat() async {
    final value = _loopMode == LoopMode.off
        ? LoopMode.all
        : _loopMode == LoopMode.all
            ? LoopMode.one
            : LoopMode.off;
    await widget.player.setLoopMode(value);
    if (mounted) setState(() => _loopMode = value);
  }

  String _time(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        title: const Text('NOW PLAYING',
          style: TextStyle(fontSize: 12, letterSpacing: 2)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: widget.songs.isEmpty
            ? const Center(child: Text('No music available'))
            : Padding(
                padding: const EdgeInsets.fromLTRB(25, 12, 25, 25),
                child: Column(
                  children: [
                    const Spacer(),
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: QueryArtworkWidget(
                          id: song.id,
                          type: ArtworkType.AUDIO,
                          artworkWidth: 290,
                          artworkHeight: 290,
                          artworkFit: BoxFit.cover,
                          nullArtworkWidget: Container(
                            width: 290,
                            height: 290,
                            color: const Color(0xFF1B3325),
                            child: const Icon(Icons.music_note,
                              color: brightGreen, size: 100),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 23,
                                fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Text(song.artist ?? 'Unknown artist',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted, fontSize: 15)),
                          ],
                        ),
                      ),
                      const Icon(Icons.graphic_eq,
                        color: brightGreen, size: 28),
                    ]),
                    const SizedBox(height: 25),
                    StreamBuilder<Duration>(
                      stream: widget.player.positionStream,
                      initialData: widget.player.position,
                      builder: (context, snapshot) {
                        final position = snapshot.data ?? Duration.zero;
                        final duration =
                            widget.player.duration ?? Duration.zero;
                        final max = duration.inMilliseconds.toDouble();
                        final value = position.inMilliseconds
                            .toDouble().clamp(0.0, max > 0 ? max : 1.0);
                        return Column(children: [
                          Slider(
                            value: value,
                            max: max > 0 ? max : 1.0,
                            activeColor: brightGreen,
                            inactiveColor: panel,
                            onChanged: max <= 0 ? null : (v) {
                              widget.player.seek(
                                Duration(milliseconds: v.round()));
                            },
                          ),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_time(position),
                                style: const TextStyle(
                                  color: muted, fontSize: 11)),
                              Text(_time(duration),
                                style: const TextStyle(
                                  color: muted, fontSize: 11)),
                            ],
                          ),
                        ]);
                      },
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: _toggleShuffle,
                          icon: Icon(Icons.shuffle,
                            color: _shuffle ? brightGreen : muted)),
                        IconButton(
                          onPressed: _previous,
                          icon: const Icon(Icons.skip_previous_rounded,
                            color: Colors.white, size: 38)),
                        StreamBuilder<PlayerState>(
                          stream: widget.player.playerStateStream,
                          builder: (context, snapshot) {
                            final playing =
                                snapshot.data?.playing ?? false;
                            return Container(
                              width: 68,
                              height: 68,
                              decoration: const BoxDecoration(
                                color: brightGreen,
                                shape: BoxShape.circle),
                              child: IconButton(
                                onPressed: () {
                                  if (playing) {
                                    widget.player.pause();
                                  } else {
                                    widget.player.play();
                                  }
                                },
                                icon: Icon(
                                  playing
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.black, size: 38),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          onPressed: _next,
                          icon: const Icon(Icons.skip_next_rounded,
                            color: Colors.white, size: 38)),
                        IconButton(
                          onPressed: _toggleRepeat,
                          icon: Icon(
                            _loopMode == LoopMode.one
                                ? Icons.repeat_one
                                : Icons.repeat,
                            color: _loopMode == LoopMode.off
                                ? muted : brightGreen)),
                      ],
                    ),
                    const Spacer(),
                  ],
                ),
              ),
      ),
    );
  }
}
