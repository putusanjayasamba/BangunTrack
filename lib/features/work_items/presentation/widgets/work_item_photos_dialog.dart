import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/photo_picker_service.dart';

/// Menampilkan dialog dokumentasi foto untuk satu item pekerjaan RAB.
/// Mengembalikan [DashboardSnapshot] terbaru apabila terjadi perubahan foto.
Future<DashboardSnapshot?> showWorkItemPhotosDialog(
  BuildContext context, {
  required RabWorkItem item,
  required DashboardRepository dashboardRepository,
  required PhotoPickerService photoPickerService,
}) {
  return showDialog<DashboardSnapshot?>(
    context: context,
    builder: (_) => _WorkItemPhotosDialog(
      item: item,
      dashboardRepository: dashboardRepository,
      photoPickerService: photoPickerService,
    ),
  );
}

class _WorkItemPhotosDialog extends StatefulWidget {
  const _WorkItemPhotosDialog({
    required this.item,
    required this.dashboardRepository,
    required this.photoPickerService,
  });

  final RabWorkItem item;
  final DashboardRepository dashboardRepository;
  final PhotoPickerService photoPickerService;

  @override
  State<_WorkItemPhotosDialog> createState() => _WorkItemPhotosDialogState();
}

class _WorkItemPhotosDialogState extends State<_WorkItemPhotosDialog> {
  final _descriptionController = TextEditingController();

  List<WorkItemPhotoEntry> _photos = const [];
  DashboardSnapshot? _latestSnapshot;
  PickedPhotoData? _selectedPhoto;
  bool _isLoadingPhotos = true;
  bool _isUploading = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadPhotos() async {
    setState(() {
      _isLoadingPhotos = true;
      _errorMessage = null;
    });

    try {
      final loaded = await widget.dashboardRepository.loadWorkItemPhotos(
        widget.item.id,
      );
      if (!mounted) return;
      setState(() {
        _photos = loaded;
        _isLoadingPhotos = false;
      });
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingPhotos = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingPhotos = false;
        _errorMessage = 'Gagal memuat dokumentasi foto.';
      });
    }
  }

  Future<void> _pickPhoto({required bool fromCamera}) async {
    if (_isUploading) return;
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final picked = fromCamera
          ? await widget.photoPickerService.pickFromCamera()
          : await widget.photoPickerService.pickFromGallery();
      if (!mounted || picked == null) return;
      setState(() {
        _selectedPhoto = picked;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = fromCamera
            ? 'Gagal mengakses kamera. Pastikan izin kamera tersedia.'
            : 'Gagal memilih foto dari galeri.';
      });
    }
  }

  Future<void> _uploadSelectedPhoto() async {
    final photo = _selectedPhoto;
    if (photo == null || _isUploading) return;

    setState(() {
      _isUploading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final updatedSnapshot = await widget.dashboardRepository
          .uploadWorkItemPhoto(
            workItemId: widget.item.id,
            bytes: photo.bytes,
            fileName: photo.fileName,
            description: _descriptionController.text.trim(),
          );
      final refreshedPhotos = await widget.dashboardRepository
          .loadWorkItemPhotos(widget.item.id);
      if (!mounted) return;
      _descriptionController.clear();
      setState(() {
        _latestSnapshot = updatedSnapshot;
        _photos = refreshedPhotos;
        _selectedPhoto = null;
        _isUploading = false;
        _successMessage = 'Foto dokumentasi berhasil diunggah.';
      });
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _errorMessage = 'Gagal menyimpan foto dokumentasi.';
      });
    }
  }

  Future<void> _deletePhoto(WorkItemPhotoEntry photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${photo.resolvedFileName}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });
    try {
      final updatedSnapshot =
          await widget.dashboardRepository.deleteWorkItemPhoto(
        photoId: photo.id,
        workItemId: widget.item.id,
      );
      final refreshedPhotos =
          await widget.dashboardRepository.loadWorkItemPhotos(widget.item.id);
      if (!mounted) return;
      setState(() {
        _latestSnapshot = updatedSnapshot;
        _photos = refreshedPhotos;
        _successMessage = 'Foto dokumentasi berhasil dihapus.';
      });
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal menghapus foto dokumentasi.');
    }
  }

  void _openFullPreview(WorkItemPhotoEntry photo) {
    showDialog<void>(
      context: context,
      builder: (previewContext) => Dialog(
        backgroundColor: AppTheme.cardBackground,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.item.name,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup pratinjau',
                      onPressed: () => Navigator.of(previewContext).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE6E9E2)),
              Flexible(
                child: Container(
                  color: const Color(0xFF11211B),
                  alignment: Alignment.center,
                  child: _photoImage(photo, fit: BoxFit.contain),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(photo.resolvedFileName,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary)),
                    const SizedBox(height: 4),
                    Text(_formatDate(photo.createdAt),
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary)),
                    if (photo.description != null &&
                        photo.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(photo.description!,
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.textPrimary)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _photoImage(WorkItemPhotoEntry photo,
      {BoxFit fit = BoxFit.cover}) {
    final bytes = photo.imageBytes;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(bytes,
          fit: fit,
          errorBuilder: (_, _, _) => const _PhotoFallback());
    }
    final url = photo.imageUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: fit,
        errorBuilder: (_, _, _) => const _PhotoFallback(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)));
        },
      );
    }
    return const _PhotoFallback();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final dialogWidth = screen.width < 808 ? screen.width - 32 : 760.0;
    final dialogHeight = screen.height < 760 ? screen.height - 32 : 720.0;
    final hPad = screen.width < 480 ? 16.0 : 24.0;

    return AlertDialog(
      backgroundColor: AppTheme.cardBackground,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: EdgeInsets.zero,
      content: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dokumentasi · ${widget.item.name}',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary)),
                        const SizedBox(height: 4),
                        Text(
                          '${_photos.length} foto tersimpan',
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(_latestSnapshot),
                    icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFE6E9E2)),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildUploadPanel(),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        _InlineMessage(message: _errorMessage!, isError: true),
                      ],
                      if (_successMessage != null) ...[
                        const SizedBox(height: 12),
                        _InlineMessage(message: _successMessage!, isError: false),
                      ],
                      const SizedBox(height: 18),
                      const Text('Foto tersimpan',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary)),
                      const SizedBox(height: 10),
                      _buildPhotoContent(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadPanel() {
    final selected = _selectedPhoto;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderNeutral),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed:
                    _isUploading ? null : () => _pickPhoto(fromCamera: false),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Pilih dari Galeri'),
              ),
              OutlinedButton.icon(
                onPressed:
                    _isUploading ? null : () => _pickPhoto(fromCamera: true),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Ambil Foto'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (selected != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderNeutral),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(selected.bytes,
                        width: 56, height: 56, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(selected.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary)),
                  ),
                  TextButton(
                    onPressed: _isUploading
                        ? null
                        : () => setState(() => _selectedPhoto = null),
                    child: const Text('Batal'),
                  ),
                ],
              ),
            )
          else
            const Text(
                'Belum ada foto dipilih. Format umum didukung (JPG/PNG/WebP). Maks 5 MB.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            enabled: !_isUploading,
            minLines: 1,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Keterangan (opsional)',
              hintText: 'Contoh: Pengecoran lantai 1 selesai',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppTheme.borderNeutral)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppTheme.borderNeutral)),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed:
                  (selected == null || _isUploading) ? null : _uploadSelectedPhoto,
              style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
              icon: _isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.cloud_upload_outlined, size: 18),
              label: Text(_isUploading ? 'Mengunggah...' : 'Unggah Foto'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoContent() {
    if (_isLoadingPhotos) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
            child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5))),
      );
    }
    if (_photos.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
            color: const Color(0xFFF8FAF6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderNeutral)),
        padding: const EdgeInsets.all(24),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_outlined, size: 36, color: AppTheme.textSecondary),
            SizedBox(height: 10),
            Text('Belum ada foto dokumentasi.',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
            SizedBox(height: 4),
            Text(
                'Foto yang disimpan akan tampil di sini dan tetap tersedia saat aplikasi dibuka kembali.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.86,
      ),
      itemCount: _photos.length,
      itemBuilder: (context, index) {
        final photo = _photos[index];
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openFullPreview(photo),
          child: _PhotoTile(photo: photo, onDelete: () => _deletePhoto(photo)),
        );
      },
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo, this.onDelete});
  final WorkItemPhotoEntry photo;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderNeutral)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(13)),
                  child: _WorkItemPhotosDialogState._photoImage(photo),
                ),
                if (onDelete != null)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onDelete,
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(Icons.delete_outline_rounded,
                              size: 18, color: Colors.redAccent),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(photo.resolvedFileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary)),
                const SizedBox(height: 2),
                Text(_formatDate(photo.createdAt),
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary)),
                if (photo.description != null &&
                    photo.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(photo.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback();
  @override
  Widget build(BuildContext context) {
    return Container(
        color: const Color(0xFFEFF2EA),
        alignment: Alignment.center,
        child: const Icon(Icons.broken_image_outlined,
            color: AppTheme.textSecondary));
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message, required this.isError});
  final String message;
  final bool isError;
  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFFB23A2E) : const Color(0xFF2E7D5B);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Text(message,
          style:
              TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
    );
  }
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  final y = local.year.toString();
  final mo = two(local.month);
  final d = two(local.day);
  final h = two(local.hour);
  final mi = two(local.minute);
  return '$y-$mo-$d $h:$mi';
}
