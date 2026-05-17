import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';

class GalleryService {
  final ImagePicker _picker = ImagePicker();

  Future<bool> requestPermissions() async {
    final camera = await Permission.camera.request();
    final photos = await _requestPhotoPermission();
    return camera.isGranted && photos;
  }

  Future<bool> _requestPhotoPermission() async {
    final state = await PhotoManager.requestPermissionExtend();
    return state.isAuth || state.hasAccess;
  }

  Future<List<AssetEntity>> loadImages() async {
    final permitted = await _requestPhotoPermission();
    if (!permitted) return [];

    final albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true,
    );
    if (albums.isEmpty) return [];

    return albums.first.getAssetListPaged(page: 0, size: 10000);
  }

  Future<bool> captureAndSave() async {
    final cameraOk = await Permission.camera.request();
    if (!cameraOk.isGranted) return false;

    final photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
    );
    if (photo == null) return false;

    await Gal.putImage(photo.path);
    return true;
  }

  Future<bool> pickFromGallery() async {
    final permitted = await _requestPhotoPermission();
    if (!permitted) return false;

    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (image == null) return false;

    // Copy into public gallery so it appears with other photos.
    await Gal.putImage(image.path);
    return true;
  }

  Future<bool> pickFromFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return false;

    final path = result.files.single.path;
    if (path == null || !File(path).existsSync()) return false;

    await Gal.putImage(path);
    return true;
  }

}
