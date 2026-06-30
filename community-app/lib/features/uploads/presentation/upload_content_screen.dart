import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:video_compress/video_compress.dart';

import '../../../core/widgets/page_frame.dart';
import '../../../models/cultural_resource.dart';
import '../../../services/firebase_providers.dart';

class UploadItem {
  final PlatformFile file;
  final UploadTask task;
  double progress = 0.0;
  String? downloadUrl;
  bool isError = false;

  UploadItem({required this.file, required this.task});
}

class UploadContentScreen extends ConsumerStatefulWidget {
  const UploadContentScreen({super.key});

  @override
  ConsumerState<UploadContentScreen> createState() => _UploadContentScreenState();
}

class _UploadContentScreenState extends ConsumerState<UploadContentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _category = culturalCategories.first;
  String? _selectedRegion;

  static const _tanzaniaRegions = [
    'Arusha', 'Dar es Salaam', 'Dodoma', 'Geita', 'Iringa', 'Kagera',
    'Katavi', 'Kigoma', 'Kilimanjaro', 'Lindi', 'Manyara', 'Mara',
    'Mbeya', 'Morogoro', 'Mtwara', 'Mwanza', 'Njombe', 'Pemba North',
    'Pemba South', 'Pwani', 'Rukwa', 'Ruvuma', 'Shinyanga', 'Simiyu',
    'Singida', 'Songwe', 'Tabora', 'Tanga', 'Zanzibar Central/South',
    'Zanzibar North', 'Zanzibar Urban/West'
  ];
  MediaType _mediaType = MediaType.image;
  final List<UploadItem> _uploads = [];
  double? _lat;
  double? _lng;
  var _saving = false;

  final _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  StreamSubscription? _audioSubscription;
  List<int> _audioBytes = [];

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _audioRecorder.dispose();
    _audioSubscription?.cancel();
    super.dispose();
  }

  Future<void> _handleUpload(PlatformFile file, {bool isVideo = false}) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    
    PlatformFile fileToUpload = file;
    
    if (isVideo && file.path != null) {
      try {
        final info = await VideoCompress.compressVideo(
          file.path!,
          quality: VideoQuality.MediumQuality,
          deleteOrigin: false,
          includeAudio: true,
        );
        if (info != null && info.file != null) {
          final bytes = await info.file!.readAsBytes();
          fileToUpload = PlatformFile(
            name: file.name,
            size: bytes.length,
            bytes: bytes,
            path: info.file!.path,
          );
        }
      } catch (e) {
        debugPrint('Video compression failed: $e');
      }
    }
    
    final service = ref.read(resourceServiceProvider);

    final task = service.uploadFileWithProgress(fileToUpload, user.uid);
    if (task == null) return;

    final item = UploadItem(file: fileToUpload, task: task);
    setState(() => _uploads.add(item));

    task.snapshotEvents.listen((event) async {
      if (!mounted) return;
      setState(() {
        item.progress = event.bytesTransferred / event.totalBytes;
      });
      if (event.state == TaskState.success) {
        final url = await event.ref.getDownloadURL();
        if (!mounted) return;
        setState(() {
          item.downloadUrl = url;
        });
      } else if (event.state == TaskState.error) {
        if (!mounted) return;
        setState(() { item.isError = true; });
      }
    });
  }

  Future<void> _pickGallery() async {
    final result = await FilePicker.platform.pickFiles(withData: true, allowMultiple: true, type: FileType.media);
    if (result != null) {
      for (final file in result.files) {
        final isVideo = file.name.toLowerCase().endsWith('.mp4') || file.name.toLowerCase().endsWith('.mov') || file.name.toLowerCase().endsWith('.mkv');
        _handleUpload(file, isVideo: isVideo);
      }
    }
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      withData: true,
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
    );
    if (result != null) {
      for (final file in result.files) {
        _handleUpload(file);
      }
    }
  }

  Future<void> _takePhoto() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      final picker = ImagePicker();
      final photo = await picker.pickImage(source: ImageSource.camera);
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        _handleUpload(PlatformFile(name: photo.name, size: bytes.length, bytes: bytes));
      }
    }
  }

  Future<void> _recordVideo() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      final picker = ImagePicker();
      final video = await picker.pickVideo(source: ImageSource.camera);
      if (video != null) {
        final bytes = await video.readAsBytes();
        _handleUpload(PlatformFile(name: video.name, size: bytes.length, bytes: bytes, path: video.path), isVideo: true);
      }
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _audioRecorder.stop();
      _audioSubscription?.cancel();
      setState(() => _isRecording = false);

      if (_audioBytes.isNotEmpty) {
        final bytes = Uint8List.fromList(_audioBytes);
        _handleUpload(PlatformFile(name: 'audio_${DateTime.now().millisecondsSinceEpoch}.m4a', size: bytes.length, bytes: bytes));
        _audioBytes = [];
      }
    } else {
      final status = await Permission.microphone.request();
      if (status.isGranted) {
        final stream = await _audioRecorder.startStream(const RecordConfig(encoder: AudioEncoder.aacLc));
        _audioSubscription = stream.listen((data) => _audioBytes.addAll(data));
        setState(() => _isRecording = true);
      }
    }
  }

  void _removeUpload(UploadItem item) {
    if (item.downloadUrl == null && !item.isError) {
      item.task.cancel();
    }
    setState(() {
      _uploads.remove(item);
    });
  }

  Future<void> _useCurrentLocation() async {
    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return;
    final position = await Geolocator.getCurrentPosition();
    setState(() {
      _lat = position.latitude;
      _lng = position.longitude;
    });
  }

  bool get _allUploaded => _uploads.isNotEmpty && _uploads.every((item) => item.downloadUrl != null);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_allUploaded) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please wait for all files to upload.')));
      return;
    }
    
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    
    setState(() => _saving = true);
    try {
      final service = ref.read(resourceServiceProvider);
      final urls = _uploads.map((i) => i.downloadUrl!).toList();
      
      await service.createResource(
        CulturalResource(
          id: '',
          title: _title.text.trim(),
          description: _description.text.trim(),
          category: _category,
          region: _selectedRegion ?? '',
          latitude: _lat,
          longitude: _lng,
          mediaUrls: urls,
          mediaType: _mediaType,
          status: ResourceStatus.pending,
          userId: user.uid,
          contributorName: user.displayName ?? 'Community Member',
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) context.go('/my-uploads');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Upload cultural content',
      subtitle: 'Submit multimedia heritage records for reviewer verification.',
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Wrap(
            runSpacing: 14,
            children: [
              TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Title'), validator: _required),
              TextFormField(controller: _description, minLines: 4, maxLines: 7, decoration: const InputDecoration(labelText: 'Description'), validator: _required),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [for (final category in culturalCategories) DropdownMenuItem(value: category, child: Text(category))],
                onChanged: (value) => setState(() => _category = value ?? _category),
              ),
              DropdownButtonFormField<String>(
                value: _selectedRegion,
                decoration: const InputDecoration(labelText: 'Region/location'),
                items: [for (final region in _tanzaniaRegions) DropdownMenuItem(value: region, child: Text(region))],
                onChanged: (value) => setState(() => _selectedRegion = value),
                validator: (value) => value == null || value.isEmpty ? 'Required' : null,
              ),
              DropdownButtonFormField<MediaType>(
                value: _mediaType,
                decoration: const InputDecoration(labelText: 'Media type'),
                items: [for (final type in MediaType.values) DropdownMenuItem(value: type, child: Text(type.name))],
                onChanged: (value) => setState(() => _mediaType = value ?? _mediaType),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(onPressed: _pickGallery, icon: const Icon(Icons.photo_library), label: const Text('Gallery')),
                  OutlinedButton.icon(onPressed: _pickDocument, icon: const Icon(Icons.description), label: const Text('Document')),
                  OutlinedButton.icon(onPressed: _takePhoto, icon: const Icon(Icons.camera_alt), label: const Text('Photo')),
                  OutlinedButton.icon(onPressed: _recordVideo, icon: const Icon(Icons.videocam), label: const Text('Video')),
                  OutlinedButton.icon(
                    onPressed: _toggleRecording, 
                    icon: Icon(_isRecording ? Icons.stop : Icons.mic), 
                    label: Text(_isRecording ? 'Stop Recording' : 'Voice Note'),
                    style: _isRecording ? OutlinedButton.styleFrom(foregroundColor: Colors.red) : null,
                  ),
                  OutlinedButton.icon(onPressed: _useCurrentLocation, icon: const Icon(Icons.my_location), label: Text(_lat == null ? 'Use GPS' : '${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)}')),
                ],
              ),
              if (_uploads.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _uploads.map((item) {
                    final hasImageBytes = item.file.bytes != null && (item.file.name.toLowerCase().endsWith('.jpg') || item.file.name.toLowerCase().endsWith('.jpeg') || item.file.name.toLowerCase().endsWith('.png'));
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: hasImageBytes 
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.memory(item.file.bytes!, width: 48, height: 48, fit: BoxFit.cover),
                            )
                          : Container(
                              width: 48, 
                              height: 48, 
                              decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(4)),
                              child: const Icon(Icons.insert_drive_file, color: Colors.grey),
                            ),
                      title: Text(item.file.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: item.isError 
                          ? const Text('Upload failed', style: TextStyle(color: Colors.red))
                          : item.downloadUrl != null 
                              ? const Text('Uploaded', style: TextStyle(color: Colors.green))
                              : Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: LinearProgressIndicator(value: item.progress),
                                ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => _removeUpload(item),
                      ),
                    );
                  }).toList(),
                ),
              FilledButton.icon(
                onPressed: (_saving || !_allUploaded) ? null : _submit,
                icon: const Icon(Icons.send_outlined),
                label: Text(_saving ? 'Submitting...' : 'Submit for review'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;
}
