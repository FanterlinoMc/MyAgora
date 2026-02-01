import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../Models/store.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/streams_providers.dart';
import '../../helpers/text_normalizer.dart';
import '../../providers/validator_provider.dart';
import '../adaptive_appbar.dart';
import '../button.dart';
import '../drop_down.dart';
import '../text_filed.dart';

class EditStore extends ConsumerStatefulWidget {
  final StoreModel? storeModel;
  final dynamic storeInfo;
  const EditStore({
    super.key,
    this.storeModel,
    required this.storeInfo,
  });

  @override
  ConsumerState<EditStore> createState() => _EditStoreState();
}

class _EditStoreState extends ConsumerState<EditStore> {
  final TextEditingController _businessName = TextEditingController();

  final TextEditingController _city = TextEditingController();

  final TextEditingController _businessPhone = TextEditingController();

  final TextEditingController _businessAdress = TextEditingController();

  final TextEditingController _webAdress = TextEditingController();

  final TextEditingController _workingHours = TextEditingController();
  final TextEditingController _productTypeController0 = TextEditingController();
  final TextEditingController _productTypeController1 = TextEditingController();
  final TextEditingController _productTypeController2 = TextEditingController();
  late FocusNode _nameFocus;
  late FocusNode _phoneFocus;
  late FocusNode _addressFocus;
  late FocusNode _cityFocus;
  late FocusNode _hoursFocus;

  @override
  void initState() {
    super.initState();
    _nameFocus = FocusNode();
    _phoneFocus = FocusNode();
    _addressFocus = FocusNode();
    _cityFocus = FocusNode();
    _hoursFocus = FocusNode();
  }

  @override
  void dispose() {
    _businessName.dispose();
    _city.dispose();
    _businessPhone.dispose();
    _businessAdress.dispose();

    _webAdress.dispose();
    _businessName.dispose();
    _workingHours.dispose();
    _productTypeController0.dispose();
    _productTypeController1.dispose();
    _productTypeController2.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _cityFocus.dispose();
    _hoursFocus.dispose();
    super.dispose();
  }

  String? _cachedMediaPath;
  String? _cachedFileName;
  bool _isVideo = false;
  UploadTask? task;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isSmallScreen = MediaQuery.of(context).size.width < 600;
      return Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: const AdaptiveAppBar(automaticallyImplyLeading: false),
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: KeyboardVisibilityBuilder(
          builder: (context, isKeyboardVisible) {
            return AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Consumer(
                builder: (context, ref, child) {
                  final store = ref.watch(storeNotifer.notifier);
                  final getStoreData = ref.watch(getStore);

                  return getStoreData.when(
                    data: (QuerySnapshot value) {
                      final data = value.docs[0];
                      final docId = data.id;
                      final originalData = data.data() as Map<String, dynamic>;
                      _businessName.text = originalData['businessName'] ?? '';
                      _businessPhone.text = originalData['businessPhone'] ?? '';
                      _businessAdress.text =
                          originalData['businesaddress'] ?? '';
                      _city.text = originalData['city'] ?? '';
                      _workingHours.text = originalData['workingHours'] ?? '';

                      _webAdress.text = originalData['businessEmail'] ?? '';
                      return Center(
                        child: SizedBox(
                          width: isSmallScreen
                              ? double.infinity
                              : _getResponsiveWidth(context),
                          child: CustomScrollView(
                            slivers: <Widget>[
                              const AdaptiveAppBar(
                                isSliver: true,
                                automaticallyImplyLeading: false,
                              ),
                              SliverList(
                                delegate: SliverChildListDelegate(
                                  <Widget>[
                                    Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Text(
                                        ref.l((l) => l.editBusinessDetails) ??
                                            'Edit your Business Details',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                    ),
                                    MyTextfiled(
                                      labelText: originalData['businessName'],
                                      hintText: originalData['businessName'],
                                      onChanged: (value) {
                                        final normalizedName =
                                            TextNormalizer.normalizeForStorage(
                                                value);
                                        store
                                            .changeBusinessName(normalizedName);
                                      },
                                      controller: _businessName,
                                      focusNode: _nameFocus,
                                      autofocus: true,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          FocusScope.of(context)
                                              .requestFocus(_phoneFocus),
                                    ),
                                    MyTextfiled(
                                      maxLength: 11,
                                      labelText: ref.l((localizations) =>
                                          localizations.businessPhone ??
                                          'Business Phone'),
                                      hintText: ref.l((localizations) =>
                                          localizations.enterPhone ??
                                          'Enter phone number'),
                                      keyboardType: TextInputType.phone,
                                      onChanged: (value) =>
                                          store.changeBusinessPhone(value),
                                      controller: _businessPhone,
                                      focusNode: _phoneFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          FocusScope.of(context)
                                              .requestFocus(_addressFocus),
                                    ),
                                    MyTextfiled(
                                      labelText: ref.l((localizations) =>
                                          localizations.businessAddress ??
                                          'Business Address'),
                                      hintText: ref.l((localizations) =>
                                          localizations.enterAddress ??
                                          'Enter address'),
                                      onChanged: (value) {
                                        final normalizedAddress =
                                            TextNormalizer.normalizeForStorage(
                                                value);
                                        store.cahangeBusinessAdress(
                                            normalizedAddress);
                                      },
                                      controller: _businessAdress,
                                      focusNode: _addressFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          FocusScope.of(context)
                                              .requestFocus(_cityFocus),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.only(
                                          top: 10,
                                          bottom: 10,
                                          left: 10,
                                          right: 10),
                                      child: DropDown(),
                                    ),
                                    MyTextfiled(
                                      labelText: ref.l((localizations) =>
                                          localizations.city ?? 'City'),
                                      hintText: ref.l((localizations) =>
                                          localizations.enterCity ??
                                          'Enter city'),
                                      onChanged: (value) {
                                        final normalizedCity =
                                            TextNormalizer.normalizeForStorage(
                                                value);
                                        store.changeCity(normalizedCity);
                                      },
                                      controller: _city,
                                      focusNode: _cityFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          FocusScope.of(context)
                                              .requestFocus(_hoursFocus),
                                    ),
                                    MyTextfiled(
                                      labelText: ref.l((localizations) =>
                                          localizations.workingHours ??
                                          'Working Hours'),
                                      hintText: ref.l((localizations) =>
                                          localizations.enterHours ??
                                          'Enter working hours'),
                                      onChanged: (value) {
                                        final normalizedHours =
                                            TextNormalizer.normalizeForStorage(
                                                value);
                                        store.changeWorkingHours(
                                            normalizedHours);
                                      },
                                      controller: _workingHours,
                                      focusNode: _hoursFocus,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) =>
                                          FocusScope.of(context).unfocus(),
                                    ),

                                    // Example usage in a widget
                                    MediaUploader(
                                      updateUpload: originalData['photoUrl'],
                                      storageFolder: 'business',
                                      onMediaSelected: (String localPath,
                                          String fileName, bool isVideo) {
                                        setState(() {
                                          _cachedMediaPath = localPath;
                                          _cachedFileName = fileName;
                                          _isVideo = isVideo;
                                        });
                                      },
                                      onUploadSuccess: (String url) {
                                        // store.upoadPhoto(url); // This line is removed
                                        // Handle the download URL
                                        AppLogger.debug('File uploaded: $url');
                                      },
                                      maxFileSizeMB: 10.0,
                                      allowedExtensions: const [
                                        'jpg',
                                        'jpeg',
                                        'png',
                                        'gif'
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 50, right: 50),
                                      child: CloudButton(
                                          width: 60,
                                          isPrimary: false,
                                          name: ref.l((l) => l.updateStore) ??
                                              'Update Store',
                                          onPressed: () async {
                                            String? downloadUrl;
                                            if (_cachedMediaPath != null &&
                                                _cachedFileName != null &&
                                                isImageFile(_cachedFileName!) &&
                                                !_isVideo) {
                                              try {
                                                downloadUrl =
                                                    await MediaUploaderHelper
                                                        .uploadToFirebaseStorage(
                                                  localPath: _cachedMediaPath!,
                                                  fileName: _cachedFileName!,
                                                  storageFolder: 'business',
                                                  isVideo: false,
                                                  onProgress: (progress) {
                                                    // Optionally update UI
                                                  },
                                                );
                                              } catch (e) {
                                                AppLogger.debug(
                                                    'Upload failed: $e');
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                      content: Text(ref.l((l) =>
                                                              l.imageUploadFailed) ??
                                                          'Image upload failed. Please try again.')),
                                                );
                                                return; // Do not proceed to save Firestore
                                              }
                                            }

                                            // Prepare updated fields
                                            final Map<String, dynamic>
                                                updatedFields = {};
                                            if (downloadUrl != null &&
                                                downloadUrl.isNotEmpty) {
                                              updatedFields['photoUrl'] =
                                                  downloadUrl;
                                            }
                                            if (_businessName.text.isNotEmpty)
                                              updatedFields['businessName'] =
                                                  _businessName.text;
                                            if (_businessPhone.text.isNotEmpty)
                                              updatedFields['businessPhone'] =
                                                  _businessPhone.text;
                                            if (_businessAdress.text.isNotEmpty)
                                              updatedFields['businesaddress'] =
                                                  _businessAdress.text;
                                            if (_city.text.isNotEmpty)
                                              updatedFields['city'] =
                                                  _city.text;
                                            if (_workingHours.text.isNotEmpty)
                                              updatedFields['workingHours'] =
                                                  _workingHours.text;
                                            if (_webAdress.text.isNotEmpty)
                                              updatedFields['webAddress'] =
                                                  _webAdress.text;

                                            // Update Firestore
                                            if (updatedFields.isNotEmpty) {
                                              await FirebaseFirestore.instance
                                                  .collection('Stores')
                                                  .doc(docId)
                                                  .update(updatedFields);

                                              // Clear local cache after successful upload and save
                                              if (_cachedMediaPath != null) {
                                                await MediaUploaderHelper
                                                    .clearCache(
                                                        _cachedMediaPath!);
                                              }

                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                      content: Text(ref.l((l) =>
                                                              l.storeUpdatedSuccessfully) ??
                                                          'Store updated successfully!')),
                                                );
                                              }
                                            } else {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                      content: Text(ref.l((l) =>
                                                              l.noChangesToUpdate) ??
                                                          'No changes to update.')),
                                                );
                                              }
                                            }
                                          }),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    error: (error, stack) {
                      return Text(
                        'something went wrong',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error),
                      );
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                },
              ),
            );
          },
        ),
      );
    });
  }

  bool _isFormValid(ValidatorProvider validators) {
    return validators.isNameValid &&
        validators.isPhoneValid &&
        validators.isAddressValid &&
        validators.isCityValid &&
        validators.isHoursValid &&
        (validators.isWebValid || _webAdress.text.isEmpty); // Web is optional
  }

  // Future<void> _handleSubmit(dynamic store) async {
  // if (_cachedMediaPath != null && _cachedFileName != null) {
  // final downloadUrl = await MediaUploaderHelper.uploadToFirebaseStorage(
  // localPath: _cachedMediaPath!,
  // fileName: _cachedFileName!,
  // storageFolder: 'business',
  // isVideo: _isVideo,
  // onProgress: (progress) {
  //    Optionally update UI
  // },
  // );
  //  Use downloadUrl as needed, e.g. store.upoadPhoto(downloadUrl);
  // store.(downloadUrl);
  // }
  // try {
  // await store.getLocationPro();
  // await store.saveUserBusiness();
  // if (context.mounted) {
  //   context.go('/ProductType');
  // }
  // } catch (e) {
  // AppLogger.debug('Error saving business: $e');
  // }
  // }

  void _handleDynamicUpdate(
      String docId, Map<String, dynamic> originalData) async {
    final Map<String, dynamic> updatedFields = {};
    if (_businessName.text != (originalData['businessName'] ?? '')) {
      updatedFields['businessName'] = _businessName.text;
    }
    if (_businessPhone.text != (originalData['businessPhone'] ?? '')) {
      updatedFields['businessPhone'] = _businessPhone.text;
    }
    if (_businessAdress.text != (originalData['businesaddress'] ?? '')) {
      updatedFields['businesaddress'] = _businessAdress.text;
    }
    if (_city.text != (originalData['city'] ?? '')) {
      updatedFields['city'] = _city.text;
    }
    if (_workingHours.text != (originalData['workingHours'] ?? '')) {
      updatedFields['workingHours'] = _workingHours.text;
    }
    if (_webAdress.text != (originalData['webAddress'] ?? '')) {
      updatedFields['webAddress'] = _webAdress.text;
    }

    if (updatedFields.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('Stores')
          .doc(docId)
          .update(updatedFields);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.l((l) => l.storeUpdatedSuccessfully) ??
                'Store updated successfully!'),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                ref.l((l) => l.noChangesToUpdate) ?? 'No changes to update.'),
          ),
        );
      }
    }
  }

  double _getResponsiveWidth(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return ResponsiveValue(
      context,
      defaultValue: 500.0,
      conditionalValues: [
        Condition.smallerThan(
          name: DESKTOP,
          value: size.width,
        ),
      ],
    ).value;
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: Theme.of(context).colorScheme.surface,
      elevation: 0,
      pinned: true,
      expandedHeight: 50,
    );
  }
}

bool isImageFile(String fileName) {
  final ext = fileName.toLowerCase();
  return ext.endsWith('.jpg') ||
      ext.endsWith('.jpeg') ||
      ext.endsWith('.png') ||
      ext.endsWith('.gif');
}

// class SignOutButton extends ConsumerWidget {
  // const SignOutButton({super.key});
//
  // @override
  // Widget build(BuildContext context, WidgetRef ref) {
    // final signInProvider = ref.watch(signInWithGoogleProvider);
//
    // return ElevatedButton(
      // style: ElevatedButton.styleFrom(
        // backgroundColor: Colors.red,
        // padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      // ),
      // onPressed: () async {
        // try {
          // await signInProvider.signOut();
          // ScaffoldMessenger.of(context).showSnackBar(
            // const SnackBar(
              // content: Text('Signed out successfully'),
              // backgroundColor: Colors.green,
            // ),
          // );
          //Navigate to the login screen or home page
          // Navigator.of(context).pushReplacementNamed('/Login');
        // } catch (e) {
          // ScaffoldMessenger.of(context).showSnackBar(
            // SnackBar(
              // content: Text('Error signing out: $e'),
              // backgroundColor: Colors.red,
            // ),
          // );
        // }
      // },
      // child: Text(
        // 'Sign Out',
        // style: bodyLarge.copyWith(color: Colors.white),
      // ),
    // );
  // }
// }
//








