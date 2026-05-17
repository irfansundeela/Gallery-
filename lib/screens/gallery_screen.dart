import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';

import '../services/gallery_service.dart';
import 'image_detail_screen.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final GalleryService _service = GalleryService();
  List<AssetEntity> _images = [];
  bool _loading = true;
  bool _permissionDenied = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _message = null;
    });

    final granted = await _service.requestPermissions();
    if (!granted) {
      setState(() {
        _loading = false;
        _permissionDenied = true;
      });
      return;
    }

    await _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _permissionDenied = false;
    });

    final images = await _service.loadImages();
    if (!mounted) return;

    setState(() {
      _images = images.reversed.toList();
      _loading = false;
    });
  }

  Future<void> _runAction(
    Future<bool> Function() action,
    String success,
    String failure,
  ) async {
    setState(() => _message = null);
    final ok = await action();
    if (!mounted) return;

    setState(() => _message = ok ? success : failure);
    if (ok) await _refresh();
  }

  void _openImage(AssetEntity asset) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ImageDetailScreen(asset: asset),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simple Gallery'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: _permissionDenied
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FloatingActionButton.extended(
                  heroTag: 'upload',
                  onPressed: () => _runAction(
                    _service.pickFromFiles,
                    'Image imported successfully',
                    'Could not import image',
                  ),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload'),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'gallery',
                  onPressed: () => _runAction(
                    _service.pickFromGallery,
                    'Image added to gallery',
                    'Could not add image',
                  ),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('From device'),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'camera',
                  onPressed: () => _runAction(
                    _service.captureAndSave,
                    'Photo saved to gallery',
                    'Could not save photo',
                  ),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                ),
              ],
            ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_permissionDenied) {
      return _PermissionPrompt(onRetry: _init, onSettings: openAppSettings);
    }

    return Column(
      children: [
        if (_message != null)
          MaterialBanner(
            content: Text(_message!),
            leading: const Icon(Icons.info_outline),
            actions: [
              TextButton(
                onPressed: () => setState(() => _message = null),
                child: const Text('Dismiss'),
              ),
            ],
          ),
        Expanded(
          child: _images.isEmpty
              ? const Center(
                  child: Text(
                    'No images yet.\nUse Camera or Upload to add photos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(4),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 4,
                      mainAxisSpacing: 4,
                    ),
                    itemCount: _images.length,
                    itemBuilder: (context, index) {
                      final asset = _images[index];
                      return GestureDetector(
                        onTap: () => _openImage(asset),
                        child: Hero(
                          tag: asset.id,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: AssetEntityImage(
                              asset,
                              isOriginal: false,
                              thumbnailSize: const ThumbnailSize.square(300),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _PermissionPrompt extends StatelessWidget {
  const _PermissionPrompt({
    required this.onRetry,
    required this.onSettings,
  });

  final VoidCallback onRetry;
  final Future<bool> Function() onSettings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Photo and camera permissions are required to use the gallery.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onSettings,
              child: const Text('Open settings'),
            ),
          ],
        ),
      ),
    );
  }
}
