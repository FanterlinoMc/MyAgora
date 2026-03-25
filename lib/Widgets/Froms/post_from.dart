import 'package:myagoraz/Widgets/adaptive_appbar.dart';
import 'package:myagoraz/helpers/change_notifiiers.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/providers/product_provider.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/text_normalizer.dart';
import '../../helpers/snackbar_helper.dart'; // Added import
import '../button.dart';
import '../card.dart';
import '../text_filed.dart';
import '../../providers/auth_provider.dart';
import 'package:uuid/uuid.dart';

class AddPost extends StatefulWidget {
  final dynamic storeInfo;
  final dynamic postImage;
  const AddPost({super.key, this.storeInfo, this.postImage});

  @override
  State<AddPost> createState() => _AddPostState(); // Renamed for clarity
}

class _AddPostState extends State<AddPost> {
  final TextEditingController _description = TextEditingController();
  String? _uploadedImageUrl;
  String? _uploadedVideoUrl;
  String? _cachedMediaPath;
  String? _cachedMediaFileName;
  bool _isVideo = false;
  bool _isLoading = false;
  double _uploadProgress = 0.0;
  int _mediaKey = 0; // Added key

  void _showFeedback(BuildContext context, String message, bool isSuccess) {
    if (isSuccess) {
      SnackBarHelper.success(context, message);
    } else {
      SnackBarHelper.error(context, message);
    }
  }

  void _clearForm() {
    setState(() {
      _description.clear();
      _uploadedImageUrl = null;
      _uploadedVideoUrl = null;
      _cachedMediaPath = null;
      _cachedMediaFileName = null;
      _isVideo = false;
      _uploadProgress = 0.0;
      _mediaKey++; // Increment key to reset uploader
    });
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: KeyboardVisibilityBuilder(
        builder: (context, isKeyboardVisible) {
          return AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Consumer(
              builder: (BuildContext context, ref, child) {
                final post = ref.read(postNotifire);
                final validators = ref.read(validatorProvider);
                final storeDocAsync = ref.watch(appStoreStreamProvider);

                return Center(
                  child: SizedBox(
                    width: ResponsiveValue(
                      context,
                      defaultValue: 500.0,
                      conditionalValues: [
                        Condition.smallerThan(name: DESKTOP, value: size.width),
                      ],
                    ).value,
                    child: CustomScrollView(
                      slivers: [
                        AdaptiveSliverAppBar(
                          title: Text(
                            ref.l((l) => l.addPost) ?? 'Add Post',
                            style: TextStyle(
                              fontSize: 25,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        SliverList(
                          delegate: SliverChildListDelegate(
                            [
                              const SizedBox(height: 15),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: MediaUploader(
                                  key: ValueKey('media_$_mediaKey'), // Use key
                                  enableVideoUpload: true,
                                  storageFolder: 'post-media',
                                  onUploadSuccess: (_) {},
                                  onMediaSelected: (String localPath,
                                      String fileName, bool isVideo) {
                                    setState(() {
                                      _cachedMediaPath = localPath;
                                      _cachedMediaFileName = fileName;
                                      _isVideo = isVideo;
                                    });
                                  },
                                  maxFileSizeMB: 100.0,
                                  allowedExtensions: const [
                                    'jpg',
                                    'jpeg',
                                    'png',
                                    'gif',
                                    'mp4',
                                    'mov',
                                    'avi',
                                    'mkv',
                                    'webm'
                                  ],
                                ),
                              ),
                              MyTextfiled(
                                color: validators.isDescriptionValid
                                    ? Theme.of(context).colorScheme.secondary
                                    : Theme.of(context).colorScheme.error,
                                validator: (value) =>
                                    validators.validateDescription(value!),
                                labelText:
                                    ref.l((l) => l.post) ?? 'Description *',
                                hintText: ref.l((l) => l.enterDescription) ??
                                    "What's on your mind?",
                                maxLines: 3,
                                controller: _description,
                                onChanged: (value) {
                                  final normalizedContent =
                                      TextNormalizer.normalizeForStorage(value);
                                  post.changePostcontent(normalizedContent);
                                },
                              ),
                              const SizedBox(height: 20),

                              if (_uploadedImageUrl != null ||
                                  _uploadedVideoUrl != null ||
                                  _description.text.isNotEmpty)
                                CloudCard(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ref.l((l) => l.preview) ?? 'Preview',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        if (_description.text.isNotEmpty)
                                          Text(
                                            _description.text,
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                            ),
                                          ),
                                        if (_uploadedImageUrl != null) ...[
                                          const SizedBox(height: 12),
                                          Stack(
                                            alignment: Alignment.topRight,
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Image.network(
                                                  _uploadedImageUrl!,
                                                  height: 300,
                                                  width: double.infinity,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.cancel,
                                                    color: Colors.white,
                                                    size: 24),
                                                onPressed: () {
                                                  setState(() {
                                                    _uploadedImageUrl = null;
                                                  });
                                                },
                                              ),
                                            ],
                                          ),
                                        ],
                                        if (_uploadedVideoUrl != null) ...[
                                          const SizedBox(height: 12),
                                          Stack(
                                            alignment: Alignment.topRight,
                                            children: [
                                              Container(
                                                height: 300,
                                                width: double.infinity,
                                                decoration: BoxDecoration(
                                                  color: Colors.black,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: Stack(
                                                    children: [
                                                      Container(
                                                        width: double.infinity,
                                                        height: 200,
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onSurface,
                                                        child: const Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                          children: [
                                                            Icon(
                                                              Icons
                                                                  .play_circle_outline,
                                                              color:
                                                                  Colors.white,
                                                              size: 48,
                                                            ),
                                                            SizedBox(height: 8),
                                                            Text(
                                                              'Video uploaded',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 16,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      Center(
                                                        child: Container(
                                                          width: 60,
                                                          height: 60,
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Theme.of(
                                                                    context)
                                                                .colorScheme
                                                                .surface
                                                                .withOpacity(
                                                                    0.2),
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          child: const Icon(
                                                            Icons.play_arrow,
                                                            color: Colors.white,
                                                            size: 32,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.cancel,
                                                    color: Colors.white,
                                                    size: 24),
                                                onPressed: () {
                                                  setState(() {
                                                    _uploadedVideoUrl = null;
                                                  });
                                                },
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 20),

                              // Submit Button
                              CloudButton(
                                isPrimary: false,
                                state: _isLoading
                                    ? CloudButtonState.processing
                                    : CloudButtonState.idle,
                                progress: _isLoading ? _uploadProgress : null,
                                name: ref.l((l) => l.post) ?? 'Post',
                                onPressed: () async {
                                  if (!validators.isDescriptionValid) {
                                    _showFeedback(
                                      context,
                                      ref.l((l) => l.pleaseEnterDescription) ??
                                          'Please enter a description',
                                      false,
                                    );
                                    return;
                                  }
                                  if (_cachedMediaPath == null ||
                                      _cachedMediaFileName == null) {
                                    _showFeedback(
                                      context,
                                      ref.l((l) => l.pleaseSelectMedia) ??
                                          'Please select an image or video',
                                      false,
                                    );
                                    return;
                                  }

                                  setState(() => _isLoading = true);
                                  try {
                                    final storeDoc = storeDocAsync.value;
                                    if (storeDoc == null || !storeDoc.exists) {
                                      throw Exception('Store profile not found. Please complete store setup first.');
                                    }

                                    final storeId = storeDoc.id;
                                    final postId = const Uuid().v4();
                                    final fileName = '$storeId/$postId/${_cachedMediaFileName!}';

                                    // Upload cached media to Supabase Storage using correct path pattern
                                    String downloadUrl =
                                        await MediaUploaderHelper
                                            .uploadToSupabaseStorage(
                                      localPath: _cachedMediaPath!,
                                      fileName: fileName,
                                      bucketName: 'post-media',
                                      onProgress: (progress) {
                                        if (mounted) {
                                          setState(() {
                                            _uploadProgress = progress / 100;
                                          });
                                        }
                                      },
                                    );
                                    if (_isVideo) {
                                      _uploadedVideoUrl = downloadUrl;
                                      _uploadedImageUrl = null;
                                    } else {
                                      _uploadedImageUrl = downloadUrl;
                                      _uploadedVideoUrl = null;
                                    }

                                    post.changeStoreId(storeId);
                                    post.changeStoreName(
                                      storeDoc.data()['business_name'] ?? '',
                                    );
                                    post.changeStoreProfile(
                                      storeDoc.data()['photo_url'] ?? '',
                                    );
                                    post.changePostCategory(
                                      storeDoc.data()['category'] ?? '',
                                    );
                                    post.changePostImage(
                                        _uploadedImageUrl ?? '');
                                    post.changePostVideo(
                                        _uploadedVideoUrl ?? '');
                                    post.savePost();

                                    if (_cachedMediaPath != null) {
                                      await MediaUploaderHelper.clearCache(
                                          _cachedMediaPath!);
                                    }

                                    _showFeedback(
                                      context,
                                      ref.l((l) => l.postCreatedSuccessfully) ??
                                          'Post created successfully!',
                                      true,
                                    );
                                    _clearForm();
                                    ref.refresh(productPro);
                                    // Return to the previous screen (Dashboard)
                                    if (context.mounted) Navigator.of(context).pop();
                                  } catch (e) {
                                    _showFeedback(
                                      context,
                                      (ref.l((l) => l.errorCreatingPost) ??
                                              'Error creating post: {error}')
                                          .replaceAll('{error}', e.toString()),
                                      false,
                                    );
                                    // Don't clear form on error so user can retry
                                  } finally {
                                    if (context.mounted) {
                                      setState(() => _isLoading = false);
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
