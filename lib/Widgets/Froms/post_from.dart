// DIRECTION CONTRACT — composing a feed post. Reached at `/AddPost` from the
// business dashboard; it pops back on success.
//
// THERE IS NO SPEC SCREEN FOR THIS. Screen 2a and 4d specify how a post is
//   *read*; nothing in the 26 specifies how one is written. So this extends
//   the system through the shared parts in `merchant_form_parts.dart`, which
//   follow the store setup step rebuilt this week.
//
// LAYOUT (2026-12-01, CTO: "make them simple"): one plain column. The photo
//   or video first (one large tap area; once picked, the thumbnail with the
//   uploader's own Remove and Change), the caption under it, and the pinned
//   Post button. The titled sections, their notes, the subtitle and the
//   caption preview were removed. The picked photo is drawn from the cache at
//   its box (`_buildThumbnail`); a video is an icon, never a player.
//
// WHAT WAS NOT TOUCHED: the data path. The description gate, the "media is
//   required" gate, the `storeId/postId/fileName` object path, the Supabase
//   upload with its progress callback, every `post.change*` write in its
//   original order, `savePost`, `clearCache`, `ref.refresh(productPro)`, the
//   snackbars and the pop are the same code in the same order, except that
//   `savePost` is now awaited and only its success clears, refreshes and pops
//   (2026-09-14). Two repairs are
//   called out at their sites: a removed file was never reported back to this
//   form, and the validator was read rather than watched, so the field never
//   redrew when its own validity changed.
//
// WIDTHS: the frame owns them. The one composition change is that this screen
//   no longer sizes itself with `responsive_framework`'s `ResponsiveValue` /
//   `Condition.smallerThan(name: DESKTOP)` — a third breakpoint table in a
//   tree that already has `AgoraTokens.webBreakpoint` and reads its own
//   constraints.

import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/remote_image_decode.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/text_normalizer.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/product_provider.dart';
import '../design_tokens.dart';
import 'merchant_form_parts.dart';

class AddPost extends ConsumerStatefulWidget {
  final dynamic storeInfo;
  final dynamic postImage;
  const AddPost({super.key, this.storeInfo, this.postImage});

  @override
  ConsumerState<AddPost> createState() => _AddPostState();
}

class _AddPostState extends ConsumerState<AddPost> {
  final TextEditingController _description = TextEditingController();
  String? _uploadedImageUrl;
  String? _uploadedVideoUrl;
  String? _cachedMediaPath;
  String? _cachedMediaFileName;

  /// The public URL of the last successful upload, and the cached selection
  /// it was uploaded from. Kept across a failed save so a retry does not
  /// upload the same file again.
  String? _uploadedMediaUrl;
  String? _uploadedForPath;
  bool _isVideo = false;
  bool _isLoading = false;
  double _uploadProgress = 0.0;
  String _stepStatus = '';
  int _mediaKey = 0;

  /// True once the owner has pressed Post at least once. Until then the two
  /// requirements are stated as requirements, not as errors.
  bool _submitted = false;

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
      _uploadedMediaUrl = null;
      _uploadedForPath = null;
      _isVideo = false;
      _submitted = false;
      _uploadProgress = 0.0;
      _stepStatus = '';
      _mediaKey++; // Increment key to reset uploader
    });
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  /// Localisations for a callback; `ref.l` reads through `watch`.
  AppLocalizations get _callbackL10n =>
      AppLocalizations(ref.read(currentLanguageProvider));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    // One plain column, in the order a post is made: the photo or video, then
    // the caption, then the pinned Post button (2026-12-01, CTO: "make them
    // simple"). No titled sections, no explanatory paragraphs, no preview.
    return MerchantFormFrame(
      title: l10n.addPost,
      onBack: Navigator.of(context).canPop()
          ? () => Navigator.of(context).pop()
          : null,
      footer: _buildFooter(l10n),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildMedia(l10n),
          const SizedBox(height: AgoraTokens.s26),
          // Scoped so a keystroke rebuilds this field and not the frame:
          // both of these are ChangeNotifiers that fire on every character.
          // The shipped screen read them instead of watching, so the
          // field's own validity never redrew it.
          Consumer(
            builder: (BuildContext context, WidgetRef ref, Widget? _) {
              final post = ref.watch(postNotifire);
              final validators = ref.watch(validatorProvider);

              return MerchantTextField(
                controller: _description,
                label: l10n.postSectionWords,
                maxLines: 5,
                errorText: _submitted && !validators.isDescriptionValid
                    ? l10n.pleaseEnterDescription
                    : null,
                onChanged: (String value) {
                  final normalizedContent =
                      TextNormalizer.normalizeForStorage(value);
                  post.changePostcontent(normalizedContent);
                  // Validity is what colours the field, so it has to be
                  // recomputed as the owner types rather than only on
                  // submit.
                  validators.validateDescription(value);
                  setState(() {});
                },
              );
            },
          ),
        ],
      ),
    );
  }

  /// Height of the empty pick area: one large tap target.
  static const double _pickAreaHeight = 168;

  /// Height of the picked photo's thumbnail.
  static const double _thumbHeight = 220;

  /// The photo or video: the chosen file's thumbnail, then platform's
  /// [MediaUploader], which owns picking, resizing (1600 px photos; GIFs and
  /// videos untouched), video compression and the cache.
  ///
  /// Its pick action is private, so the large empty tap area is its own
  /// button made tall through the outlined-button theme: the button's style
  /// sets padding, edge, shape and fill but not `minimumSize`, which therefore
  /// comes from the theme. Once a file is chosen the theme is not applied,
  /// and the uploader's own file row (with Remove) and Change button are the
  /// small change and remove.
  Widget _buildMedia(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasMedia = _cachedMediaPath != null && _cachedMediaFileName != null;
    final missing = _submitted && !hasMedia;

    final Widget uploader = MediaUploader(
      key: ValueKey('media_$_mediaKey'),
      enableVideoUpload: true,
      storageFolder: 'post-media',
      pickLabel: l10n.postMediaAdd,
      changeLabel: l10n.postMediaChange,
      selectedLabel: _isVideo
          ? l10n.postMediaReadyVideo
          : l10n.postMediaReadyPhoto,
      removeTooltip: l10n.storeSetupPhotoRemove,
      onUploadSuccess: (_) {},
      onMediaSelected: (String localPath, String fileName, bool isVideo) {
        setState(() {
          _cachedMediaPath = localPath;
          _cachedMediaFileName = fileName;
          _isVideo = isVideo;
          _uploadedMediaUrl = null;
          _uploadedForPath = null;
        });
      },
      // Without this the form kept believing a removed file was still
      // there — and submit *requires* a cached path, so it would upload
      // a cache entry that had been cleared and fail with "Cached media
      // not found". `onMediaSelected` takes non-nullable arguments, so
      // clearing cannot be reported through it.
      onCleared: () {
        setState(() {
          _cachedMediaPath = null;
          _cachedMediaFileName = null;
          _isVideo = false;
          _uploadedMediaUrl = null;
          _uploadedForPath = null;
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
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (hasMedia) _buildThumbnail(),
        // The theme wraps the uploader in both states, and is keyed, so the
        // uploader's State (which holds the picked file) survives the
        // thumbnail and the error line appearing around it.
        Theme(
          key: const ValueKey<String>('post-media-uploader'),
          data: hasMedia
              ? theme
              : theme.copyWith(
                  outlinedButtonTheme: OutlinedButtonThemeData(
                    // Merged into the app's outlined-button theme, so only
                    // the height changes.
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(_pickAreaHeight),
                    ).merge(theme.outlinedButtonTheme.style),
                  ),
                ),
          child: uploader,
        ),
        if (missing) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            l10n.pleaseSelectMedia,
            style: ref
                .localizedStyle(kMerchantSmallStyle)
                .copyWith(color: colorScheme.error, fontWeight: FontWeight.w500),
          ),
        ],
      ],
    );
  }

  /// The picked file as it will be posted: a photo drawn from the cache
  /// (bytes in memory on the web, a file elsewhere) decoded at the box's size,
  /// or a video icon. No player is created for a preview: that would be a
  /// controller with its own pause and dispose to manage.
  Widget _buildThumbnail() {
    final colorScheme = Theme.of(context).colorScheme;
    final String picked = _cachedMediaPath!;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int? decode = coverDecodeWidth(context, width, _thumbHeight);

        Widget placeholder(IconData icon) => Center(
              child: Icon(
                icon,
                size: AgoraTokens.icon24 * 2,
                color: colorScheme.onSurfaceVariant,
              ),
            );

        final Widget image;
        if (_isVideo) {
          image = placeholder(Icons.videocam_rounded);
        } else if (kIsWeb) {
          final bytes = MediaUploaderHelper.getWebMedia(picked);
          image = bytes == null
              ? placeholder(Icons.image_rounded)
              : Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  cacheWidth: decode,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) =>
                      placeholder(Icons.image_rounded),
                );
        } else {
          image = Image.file(
            File(picked),
            fit: BoxFit.cover,
            cacheWidth: decode,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => placeholder(Icons.image_rounded),
          );
        }

        return Container(
          height: _thumbHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(kMerchantControlRadius),
            border: Border.all(
              color: colorScheme.outline,
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          child: SizedBox.expand(child: image),
        );
      },
    );
  }

  Widget _buildFooter(AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_isLoading) ...<Widget>[
          MerchantProgressLine(progress: _uploadProgress, status: _stepStatus),
          const SizedBox(height: AgoraTokens.s14),
        ],
        MerchantPrimaryButton(
          label: l10n.postPublish,
          isBusy: _isLoading,
          onPressed: _handlePost,
        ),
      ],
    );
  }

  /// The shipped publish sequence, apart from the `_submitted` flag, the step
  /// status the footer shows, and (2026-09-14) an awaited `savePost` whose
  /// failure keeps the composer open, plus no re-upload on a retry.
  Future<void> _handlePost() async {
    if (_isLoading) return;

    final post = ref.read(postNotifire);
    final validators = ref.read(validatorProvider);
    final storeDocAsync = ref.read(appStoreStreamProvider);
    final l10n = _callbackL10n;

    if (!_submitted && mounted) setState(() => _submitted = true);

    if (!validators.isDescriptionValid) {
      _showFeedback(context, l10n.pleaseEnterDescription, false);
      return;
    }
    if (_cachedMediaPath == null || _cachedMediaFileName == null) {
      _showFeedback(context, l10n.pleaseSelectMedia, false);
      return;
    }

    setState(() {
      _isLoading = true;
      _uploadProgress = 0.0;
      _stepStatus = l10n.postUploading;
    });

    try {
      final storeDoc = storeDocAsync.value;
      if (storeDoc == null || !storeDoc.exists) {
        throw Exception(
            'Store profile not found. Please complete store setup first.');
      }

      final storeId = storeDoc.id;

      // A retry after a failed save reuses the file already uploaded for this
      // same selection, so a second press does not leave a second copy in the
      // bucket. Choosing or removing media clears it.
      final String downloadUrl;
      final alreadyUploaded = _uploadedMediaUrl;
      if (alreadyUploaded != null && _uploadedForPath == _cachedMediaPath) {
        downloadUrl = alreadyUploaded;
      } else {
        final postId = const Uuid().v4();
        final fileName = '$storeId/$postId/${_cachedMediaFileName!}';

        // Upload cached media to Supabase Storage using correct path pattern
        downloadUrl = await MediaUploaderHelper.uploadToSupabaseStorage(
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
        _uploadedMediaUrl = downloadUrl;
        _uploadedForPath = _cachedMediaPath;
      }
      if (_isVideo) {
        _uploadedVideoUrl = downloadUrl;
        _uploadedImageUrl = null;
      } else {
        _uploadedImageUrl = downloadUrl;
        _uploadedVideoUrl = null;
      }

      if (mounted) setState(() => _stepStatus = l10n.postPublishing);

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
      post.changePostImage(_uploadedImageUrl ?? '');
      post.changePostVideo(_uploadedVideoUrl ?? '');

      // Awaited: the insert can fail (RLS, network, signed out), and
      // `createPost` reports that as `false` rather than throwing. Until
      // 2026-09-14 this was not awaited, so a lost post still said "Post
      // created" and closed the composer. On failure nothing below runs: the
      // cached media, the caption and the screen all stay for a retry.
      final saved = await post.savePost();
      if (!saved) {
        if (mounted) {
          _showFeedback(
            context,
            l10n.errorCreatingPost
                .replaceAll('{error}', l10n.somethingWentWrong),
            false,
          );
        }
        return;
      }

      if (_cachedMediaPath != null) {
        await MediaUploaderHelper.clearCache(_cachedMediaPath!);
      }

      if (context.mounted) {
        _showFeedback(context, l10n.postCreatedSuccessfully, true);
      }
      _clearForm();
      ref.refresh(productPro);
      // Return to the previous screen (Dashboard)
      if (context.mounted) Navigator.of(context).pop();
    } catch (e) {
      if (context.mounted) {
        _showFeedback(
          context,
          l10n.errorCreatingPost.replaceAll('{error}', e.toString()),
          false,
        );
      }
      // Don't clear form on error so user can retry
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _stepStatus = '';
        });
      }
    }
  }
}
