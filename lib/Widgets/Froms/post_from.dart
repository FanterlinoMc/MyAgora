// DIRECTION CONTRACT — composing a feed post. Reached at `/AddPost` from the
// business dashboard; it pops back on success.
//
// THERE IS NO SPEC SCREEN FOR THIS. Screen 2a and 4d specify how a post is
//   *read*; nothing in the 26 specifies how one is written. So this extends
//   the system through the shared parts in `merchant_form_parts.dart`, which
//   follow the store setup step rebuilt this week.
//
// THE PREVIEW NOW PREVIEWS SOMETHING. The block this replaced was gated on
//   `_uploadedImageUrl` / `_uploadedVideoUrl`, and those two are assigned
//   nowhere except inside the submit handler, *after* the upload succeeds and
//   immediately before `_clearForm()` empties the form and the screen pops —
//   `onUploadSuccess` discarded its argument. Neither branch could ever render
//   for a reader. What a composer can honestly show before publishing is what
//   it actually holds: the caption as typed, and the name and kind of the file
//   the picker cached. That is what it shows, and it says it is not published.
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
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

    return MerchantFormFrame(
      title: l10n.addPost,
      subtitle: l10n.postComposeSubtitle,
      onBack: Navigator.of(context).canPop()
          ? () => Navigator.of(context).pop()
          : null,
      footer: _buildFooter(l10n),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantSection(
            title: l10n.postSectionMedia,
            note: l10n.postSectionMediaNote,
            showRule: false,
            children: <Widget>[_buildMediaPanel(l10n)],
          ),
          MerchantSection(
            title: l10n.postSectionWords,
            note: l10n.postSectionWordsNote,
            children: <Widget>[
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
                    label: l10n.post,
                    hint: l10n.enterDescription,
                    maxLines: 4,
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
              _buildPreview(l10n),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMediaPanel(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasMedia = _cachedMediaPath != null && _cachedMediaFileName != null;
    final missing = _submitted && !hasMedia;

    return MerchantPanel(
      borderColor: missing
          ? colorScheme.error
          // The theme's primary, not the dark-signage `accent` (a pale pink
          // that all but vanished as a rule on the light page).
          : hasMedia
              ? colorScheme.primary
              : null,
      borderWidth: missing || hasMedia ? AgoraTokens.focusRingWidth : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantPanelHeader(
            icon: hasMedia
                ? (_isVideo
                    ? Icons.videocam_rounded
                    : Icons.check_circle_rounded)
                : Icons.add_photo_alternate_outlined,
            title: l10n.postSectionMedia,
            tint: missing
                ? colorScheme.error
                : hasMedia
                    ? AgoraTokens.accentOn(context)
                    : colorScheme.onSurfaceVariant,
            marker: hasMedia ? null : l10n.storeSetupRequired,
            markerIsMissing: missing,
          ),
          if (hasMedia) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            Text(
              _isVideo ? l10n.postMediaReadyVideo : l10n.postMediaReadyPhoto,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ],
          MediaUploader(
            key: ValueKey('media_$_mediaKey'),
            enableVideoUpload: true,
            storageFolder: 'post-media',
            pickLabel: l10n.postMediaAdd,
            changeLabel: l10n.postMediaChange,
            selectedLabel: l10n.storeSetupPhotoSelected,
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
          ),
        ],
      ),
    );
  }

  /// What the composer actually holds, before anything is published.
  ///
  /// Not the post as the feed will draw it: the media is a local cache entry
  /// with no URL yet, and drawing a frame around a file this screen cannot
  /// render would be a picture of a post rather than the post.
  Widget _buildPreview(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;
    final caption = _description.text.trim();
    if (caption.isEmpty) return const SizedBox.shrink();

    return MerchantPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(l10n.preview),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: kMerchantControlGap),
          Text(
            caption,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurface),
          ),
          if (_cachedMediaFileName != null) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            Row(
              children: <Widget>[
                Icon(
                  _isVideo ? Icons.videocam_rounded : Icons.image_rounded,
                  size: AgoraTokens.icon15,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _cachedMediaFileName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.footnote115)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          MerchantNote(text: l10n.postPreviewNote),
        ],
      ),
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
          label: l10n.post,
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
