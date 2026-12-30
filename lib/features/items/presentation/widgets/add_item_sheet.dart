import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/typography.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/fullscreen_image.dart';
import '../../data/item.dart';
import 'item_form_sheet.dart';

part 'item_photo_picker.dart';

class AddItemSheet extends StatefulWidget {
  const AddItemSheet({
    super.key,
    required this.onSubmit,
    this.initialItem,
    this.onSubmitted,
    this.categories = const [],
    this.popOnSubmit = true,
    this.onCancel,
  });

  final Future<Item> Function(
    String name,
    String categoryId,
    String description,
    List<MultipartFilePart> photos,
  )
  onSubmit;
  final Item? initialItem;
  final ValueChanged<Item>? onSubmitted;
  final List<ItemCategory> categories;
  final bool popOnSubmit;
  final VoidCallback? onCancel;

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<AddItemSheet> {
  final _imagePicker = ImagePicker();
  late List<ItemPhoto> _existingPhotos = widget.initialItem?.photos ?? const [];
  final List<_PendingItemPhoto> _newPhotos = [];
  bool _submitting = false;
  bool _pickingPhotos = false;
  String? _error;

  static const _maxPhotos = 6;
  static const _photoMaxDimension = 1600.0;
  static const _photoQuality = 82;
  static const _previewCacheSize = 156;

  Future<void> _submit(ItemDraft draft) async {
    if (_submitting || _pickingPhotos) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final item = await widget.onSubmit(
        draft.name,
        draft.categoryId,
        draft.description,
        await _photoParts(),
      );
      if (mounted) {
        if (widget.popOnSubmit) {
          AppToast.show(context, '添加成功', success: true);
          Navigator.of(context).pop(item);
        } else {
          widget.onSubmitted?.call(item);
        }
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is StateError ? error.message : error.toString(),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _pickImage() async {
    if (_photoCount >= _maxPhotos || _pickingPhotos || _submitting) return;
    setState(() => _pickingPhotos = true);
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (context) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black12,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('从相册选择'),
                    onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: const Text('拍照'),
                    onTap: () => Navigator.of(context).pop(ImageSource.camera),
                  ),
                ],
              ),
            ),
          );
        },
      );
      if (source == null || !mounted) return;
      final remaining = _maxPhotos - _photoCount;
      final List<XFile> images;
      if (source == ImageSource.gallery && remaining > 1) {
        images = await _imagePicker.pickMultiImage(
          maxWidth: _photoMaxDimension,
          maxHeight: _photoMaxDimension,
          imageQuality: _photoQuality,
          requestFullMetadata: false,
          limit: remaining,
        );
      } else {
        final image = await _imagePicker.pickImage(
          source: source,
          maxWidth: _photoMaxDimension,
          maxHeight: _photoMaxDimension,
          imageQuality: _photoQuality,
          requestFullMetadata: false,
        );
        images = image == null ? [] : [image];
      }
      for (final image in images.take(remaining)) {
        final bytes = await image.readAsBytes();
        if (!mounted) return;
        setState(() {
          _newPhotos.add(
            _PendingItemPhoto(
              fileName: image.name,
              contentType: _contentTypeFor(image.name),
              bytes: bytes,
            ),
          );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = '照片添加失败，请重试');
      }
    } finally {
      if (mounted) setState(() => _pickingPhotos = false);
    }
  }

  int get _photoCount => _existingPhotos.length + _newPhotos.length;

  bool get _photoListChanged {
    final initialPhotos = widget.initialItem?.photos ?? const <ItemPhoto>[];
    if (_newPhotos.isNotEmpty) return true;
    if (_existingPhotos.length != initialPhotos.length) return true;
    for (var index = 0; index < initialPhotos.length; index += 1) {
      if (_existingPhotos[index].id != initialPhotos[index].id) return true;
    }
    return false;
  }

  Future<List<MultipartFilePart>> _photoParts() async {
    if (!_photoListChanged) return const [];
    if (_photoCount == 0 && (widget.initialItem?.photos.isNotEmpty ?? false)) {
      throw StateError('请至少保留一张照片，或添加新照片后再保存');
    }
    final parts = <MultipartFilePart>[];
    for (final photo in _existingPhotos) {
      final url = photo.bestSourceUrl;
      if (url.isEmpty) continue;
      parts.add(
        MultipartFilePart(
          fieldName: 'photos',
          fileName: _fileNameForRemotePhoto(photo),
          contentType: _contentTypeFor(url),
          bytes: _readRemotePhoto(url),
        ),
      );
    }
    for (final photo in _newPhotos) {
      parts.add(
        MultipartFilePart(
          fieldName: 'photos',
          fileName: photo.fileName,
          contentType: photo.contentType,
          bytes: Future.value(photo.bytes),
        ),
      );
    }
    return parts;
  }

  Future<List<int>> _readRemotePhoto(String url) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('图片读取失败', uri: Uri.parse(url));
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
      }
      return bytes;
    } finally {
      client.close(force: true);
    }
  }

  String _fileNameForRemotePhoto(ItemPhoto photo) {
    final extension = _extensionFor(photo.bestSourceUrl);
    final id = photo.id.isEmpty ? 'existing' : photo.id;
    return '$id$extension';
  }

  String _extensionFor(String fileNameOrUrl) {
    final lower = fileNameOrUrl.toLowerCase().split('?').first;
    if (lower.endsWith('.png')) return '.png';
    if (lower.endsWith('.webp')) return '.webp';
    if (lower.endsWith('.gif')) return '.gif';
    if (lower.endsWith('.jpeg')) return '.jpeg';
    return '.jpg';
  }

  String _contentTypeFor(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    if (lower.endsWith('.gif')) {
      return 'image/gif';
    }
    return 'image/jpeg';
  }

  Widget _photoGrid() => _PhotoPickerGrid(
    existingPhotos: _existingPhotos,
    newPhotos: _newPhotos,
    enabled: !_submitting && !_pickingPhotos,
    maxPhotos: _maxPhotos,
    onAdd: _pickImage,
    onRemoveExisting: (index) {
      setState(() {
        _existingPhotos = [
          ..._existingPhotos.take(index),
          ..._existingPhotos.skip(index + 1),
        ];
      });
    },
    onRemoveNew: (index) {
      setState(() => _newPhotos.removeAt(index));
    },
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.initialItem;
    return ItemFormSheet(
      initial: item == null
          ? null
          : ItemDraft(
              name: item.name,
              description: item.description,
              categoryId: item.categoryId,
              categoryName: item.categoryName,
              categoryKey: item.categoryKey,
            ),
      categories: widget.categories,
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _photoGrid(),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: PicpacTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      saving: _submitting,
      onClose: widget.onCancel,
      onSubmit: _pickingPhotos ? null : _submit,
    );
  }
}
