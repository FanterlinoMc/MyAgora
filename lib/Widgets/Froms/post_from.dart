import 'package:Myagoraz/Widgets/adaptive_appbar.dart';
import 'package:Myagoraz/helpers/change_notifiiers.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/text_normalizer.dart';
import '../button.dart';
import '../card.dart';
import '../text_filed.dart';

class AddPost extends StatefulWidget {
  final dynamic storeInfo;
  final dynamic postImage;
  const AddPost({super.key, this.storeInfo, this.postImage});

  @override
  State<AddPost> createState() => _ProductState();
}

class _ProductState extends State<AddPost> {
  final TextEditingController _description = TextEditingController();
  String? _uploadedImageUrl;
  String? _uploadedVideoUrl;
  String? _cachedMediaPath;
  String? _cachedMediaFileName;
  bool _isVideo = false;
  bool _isLoading = false;

  void _showFeedback(BuildContext context, String message, bool isSuccess,
      {String? dismissLabel}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isSuccess
            ? Theme.of(context).colorScheme.secondary
            : Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        action: SnackBarAction(
          label: dismissLabel ?? 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  void _clearForm() {
    setState(() {
      _description.clear();
      _uploadedImageUrl = null;
      _uploadedVideoUrl = null;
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
                                  enableVideoUpload: true,
                                  storageFolder: 'Posts',
                                  onUploadSuccess:
                                      (_) {}, // Not used in cache-first mode
                                  onMediaSelected: (String localPath,
                                      String fileName, bool isVideo) {
                                    setState(() {
                                      _cachedMediaPath = localPath;
                                      _cachedMediaFileName = fileName;
                                      _isVideo = isVideo;
                                    });
                                  },
                                  maxFileSizeMB: 100.0, // Increased for videos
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
                              // Post Preview Section
                              if (_uploadedImageUrl != null ||
                                  _uploadedVideoUrl != null ||
                                  _description.text.isNotEmpty)
                                CloudCard(
                                  // height: 400,
                                  // margin:
                                  // const EdgeInsets.symmetric(horizontal: 16),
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
                                                icon: const Icon(
                                                  Icons.cancel,
                                                  color: Colors.white,
                                                  size: 24,
                                                ),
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
                                                      // Video thumbnail or placeholder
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
                                                      // Play button overlay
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
                                                                .withValues(
                                                                    alpha: 0.2),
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
                                                icon: const Icon(
                                                  Icons.cancel,
                                                  color: Colors.white,
                                                  size: 24,
                                                ),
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
                              // Media Upload Section

                              const SizedBox(height: 20),
                              if (_isLoading)
                                const Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: CircularProgressIndicator(),
                                )
                              else
                                CloudButton(
                                  isPrimary: false,
                                  name: ref.l((l) => l.post) ?? 'Post',
                                  onPressed: () async {
                                    if (!validators.isDescriptionValid) {
                                      _showFeedback(
                                        context,
                                        ref.l((l) =>
                                                l.pleaseEnterDescription) ??
                                            'Please enter a description',
                                        false,
                                        dismissLabel: ref.l((l) => l.dismiss) ??
                                            'Dismiss',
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
                                        dismissLabel: ref.l((l) => l.dismiss) ??
                                            'Dismiss',
                                      );
                                      return;
                                    }

                                    setState(() => _isLoading = true);
                                    try {
                                      // Upload cached media to Firebase Storage
                                      String downloadUrl =
                                          await MediaUploaderHelper
                                              .uploadToFirebaseStorage(
                                        localPath: _cachedMediaPath!,
                                        fileName: _cachedMediaFileName!,
                                        storageFolder: 'Posts',
                                        isVideo: _isVideo,
                                        onProgress: (progress) {
                                          // Optionally, show upload progress
                                        },
                                      );
                                      if (_isVideo) {
                                        _uploadedVideoUrl = downloadUrl;
                                        _uploadedImageUrl = null;
                                      } else {
                                        _uploadedImageUrl = downloadUrl;
                                        _uploadedVideoUrl = null;
                                      }

                                      post.changeStoreName(
                                        await ReadCache.getString(
                                                key: 'name') ??
                                            '',
                                      );
                                      post.changeStoreProfile(
                                        await ReadCache.getString(
                                                key: 'photoUrl') ??
                                            '',
                                      );
                                      post.changePostCategory(
                                        await ReadCache.getString(
                                                key: 'routeId') ??
                                            '',
                                      );
                                      post.changePostImage(
                                          _uploadedImageUrl ?? '');
                                      // Add video URL to post data
                                      post.changePostVideo(
                                          _uploadedVideoUrl ?? '');
                                      post.savePost();

                                      // Clear local cache after successful upload and save
                                      if (_cachedMediaPath != null) {
                                        await MediaUploaderHelper.clearCache(
                                            _cachedMediaPath!);
                                      }

                                      _showFeedback(
                                        context,
                                        ref.l((l) =>
                                                l.postCreatedSuccessfully) ??
                                            'Post created successfully!',
                                        true,
                                        dismissLabel: ref.l((l) => l.dismiss) ??
                                            'Dismiss',
                                      );
                                      _clearForm();
                                      setState(() {
                                        _cachedMediaPath = null;
                                        _cachedMediaFileName = null;
                                        _isVideo = false;
                                      });
                                      // Refresh the posts list
                                      ref.refresh(productPro);
                                    } catch (e) {
                                      _showFeedback(
                                        context,
                                        (ref.l((l) => l.errorCreatingPost) ??
                                                'Error creating post: {error}')
                                            .replaceAll(
                                                '{error}', e.toString()),
                                        false,
                                        dismissLabel: ref.l((l) => l.dismiss) ??
                                            'Dismiss',
                                      );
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
