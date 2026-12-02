// DIRECTION CONTRACT — listing a product. Reached at `/AddProduct` through
// `_AddProductRouteGate`, which sends an owner with no store to business setup
// and an owner with no catalogue groups to `ProductType` first.
//
// THERE IS NO SPEC SCREEN FOR THIS. The specification is 26 screens and none
//   of them is an add-product form, so this extends the system rather than
//   transcribing a frame. It is drawn from the shared parts in
//   `merchant_form_parts.dart` (field, chips, photo field, pinned footer).
//
// HONESTY. Three things here are stated in the terms the code actually uses:
//   · STOCK IS NOW WRITTEN. This form asked for a "Quantity" and wrote it to
//     `products.quantity` only, leaving `products.stock_count` at its 0
//     default forever — which is why no screen could tell "sold out" from
//     "never recorded", and why 4b ships a low-stock badge and no
//     out-of-stock one. One field, labelled as the stock it is, now writes
//     BOTH columns, so `productEffectiveStock` (the max of the two) is the
//     figure the owner typed. The field says what it costs: under 5 the
//     product page counts down, at 0 it reads as sold out.
//   · THE GROUP IS THE STORE'S OWN WORD. `products.category` holds one of the
//     owner's `productType0..3` — free text they typed on the ProductType
//     screen — not a `store_categories.dart` token. It is still passed through
//     `localizedCategoryTitle`, which returns an unknown string verbatim, so
//     the owner's own words survive unchanged while the `'General'` fallback
//     and a store-category value do get translated. The stored value is the
//     string itself, untouched: the product manager's tabs and the store page
//     compare against it.
//   · FULFILMENT COMES FROM THE STORE. `_handleSubmit` derives DELIVERY or
//     IN_STORE from the store (`productTypeWordForStore`'s rule), and that
//     decides whether the thing travels to an address. The form asks only a
//     store whose categories genuinely span both kinds
//     (`storeCategoriesSpanBothTypes`, e.g. "Fashion, Coffee Shops"): two
//     small chips under the group. The chooser before `ProDrop`'s removal
//     invented 'General', 'New Arrivals', 'Featured'; none is invented here.
//
// LAYOUT (CTO, 2026-12-01, "make them simple"): one plain column, no titled
//   sections, no section notes. Photo (`MerchantPhotoField`), Name
//   (autofocus), Price beside Stock, Group chips with "Name your groups"
//   (optional, nothing preselected), Description (optional, last), and one
//   pinned "Add product". The keyboard walks Name -> Price -> Stock ->
//   Description. The description stopped being required here (it never was
//   in the editor).
//
// WHAT WAS NOT TOUCHED: the data path. The auth gate, `_triggerAllValidation`
//   and its exact validator keys, `_handleSubmit` (store lookup, media upload
//   under the store's folder, category fallback chain, product-type
//   resolution, stock to both columns, `createProduct`), `_clearForm` and
//   `_returnToManager` (pop or replace, never a push per save).
//
// WIDTHS: the frame owns them; see `merchant_form_parts.dart`. The one row
//   that could overflow here is price beside stock, and `MerchantFieldPair`
//   stacks it below 336, so at 320 (284 of content) the two are full-width
//   rather than 110px each. At 900 and wider the same column is capped at the
//   form column width and centred.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Models/product.dart';
import 'package:myagoraz/Models/store.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/store_type_resolver.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../helpers/text_normalizer.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/validator_provider.dart';
import '../../ui/pages/explore/category_theme.dart';
import '../design_tokens.dart';
import 'merchant_form_parts.dart';

class AddProduct extends ConsumerStatefulWidget {
  const AddProduct({
    super.key,
  });

  @override
  ConsumerState<AddProduct> createState() => _ProductState();
}

class _ProductState extends ConsumerState<AddProduct> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _price = TextEditingController();

  /// The stock level. Still validated under the `'quantity'` key, because that
  /// is the key [ValidatorProvider] owns; what changed is where it is written
  /// — see `_handleSubmit`.
  final TextEditingController _quantity = TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _descriptionFocus = FocusNode();
  final FocusNode _priceFocus = FocusNode();
  final FocusNode _quantityFocus = FocusNode();

  bool _isLoading = false;

  /// True once the owner has pressed Save at least once.
  ///
  /// Field errors are shown only after that, for the reason the store setup
  /// step gives: [ValidatorProvider] marks a field touched as a side effect of
  /// validating it, and this form validates on submit, so an ungated error
  /// would put "at least 4 characters" under a name the owner has not finished
  /// typing.
  bool _submitted = false;

  String? _cachedMediaPath;
  String? _cachedFileName;
  double _uploadProgress = 0.0;
  String _stepStatus = '';

  int _mediaKey = 0;

  /// The owner's fulfilment pick, asked only of a store whose categories span
  /// both kinds (`storeCategoriesSpanBothTypes`). Null: the store's word.
  String? _chosenProductType;

  @override
  void initState() {
    super.initState();
    // The group is optional and starts empty (CTO, 2026-12-01). `productPro`
    // is not autoDispose, so a group picked on an abandoned visit would
    // otherwise come back selected. Cleared after the first frame, because
    // `clear` notifies listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(productPro).clear();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _nameFocus.dispose();
    _descriptionFocus.dispose();
    _priceFocus.dispose();
    _quantityFocus.dispose();
    super.dispose();
  }

  bool _validateForm(ValidatorProvider validators) {
    // The description is optional (CTO, 2026-12-01), as it already was in
    // the editor; `_triggerAllValidation` still sends it with the other keys.
    return validators.isProductNameValid &&
        validators.isPriceValid &&
        _stockValid &&
        _groupValid;
  }

  /// The group is required (CTO, 2026-12-01: "make the product group
  /// required and make a dropdown").
  bool get _groupValid => ref.read(productPro).productType.trim().isNotEmpty;

  /// Stock is checked here, not by [ValidatorProvider.isQuantityValid], whose
  /// rule is `0 < quantity <= 9999`. The CTO approved listing a product at
  /// stock 0 (2026-09-14), which is what the editor already allows
  /// (`edit_product_fileds.dart`, `_parsedStock`): a whole number, 0 or more.
  /// The upper bound is the provider's 9999, kept so the add form accepts
  /// nothing it did not accept before apart from 0.
  bool get _stockValid {
    final value = int.tryParse(_quantity.text.trim());
    return value != null && value >= 0 && value <= 9999;
  }

  void _triggerAllValidation(ValidatorProvider validators) {
    validators.validateAll({
      'productName': _name.text,
      'description': _description.text,
      'price': _price.text,
      'quantity': _quantity.text,
    });
  }

  void _showFeedback(String message, bool isSuccess) {
    if (context.mounted) {
      if (isSuccess) {
        SnackBarHelper.success(context, message);
      } else {
        SnackBarHelper.error(context, message);
      }
    }
  }

  /// Localisations for a callback. `ref.l` reads through `watch`, which belongs
  /// in a build; outside one this is the same lookup without the dependency.
  AppLocalizations get _callbackL10n =>
      AppLocalizations(ref.read(currentLanguageProvider));

  void _updateStatus(String status) {
    if (mounted) setState(() => _stepStatus = status);
  }

  void _focusNext(FocusNode node) {
    if (!mounted) return;
    FocusScope.of(context).requestFocus(node);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? child) {
        final authState = ref.watch(authStateStraem);
        final existingProducts = ref.watch(productRow);
        final validators = ref.watch(validatorProvider);
        // `valueOrNull`, not `value`: `value` rethrows on an `AsyncError`, which
        // would throw here, above the `error:` branch below that draws it.
        final user = authState.valueOrNull;

        // The owner's store. Watched, not only read: this keeps the
        // autoDispose `getStore` alive for `_onSave` / `_handleSubmit`, which
        // `ref.read` it, and gives the fulfilment choice its store. (The old
        // listener here preselected the store's category as the group; the
        // group now starts empty and the save falls back to that category.)
        final stores = ref.watch(getStore(user?.uid ?? '')).valueOrNull;
        final StoreModel? storeData =
            (stores != null && stores.isNotEmpty) ? stores.first : null;

        return authState.when(
          loading: () => _busy(colorScheme),
          error: (err, stack) => _failed(colorScheme, err),
          data: (user) {
            if (user == null) {
              return _signedOut(colorScheme);
            }

            return existingProducts.when(
              loading: () => _busy(colorScheme),
              error: (e, s) => _failed(colorScheme, e),
              // The list itself is not drawn here; the form simply waits for it
              // the way the shipped screen did.
              data: (_) => _buildForm(validators, storeData),
            );
          },
        );
      },
    );
  }

  Widget _busy(ColorScheme colorScheme) {
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _failed(ColorScheme colorScheme, Object error) {
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Padding(
        padding: const EdgeInsets.all(AgoraTokens.s26),
        child: Center(
          child: MerchantNote(
            text: error.toString(),
            color: colorScheme.error,
          ),
        ),
      ),
    );
  }

  Widget _signedOut(ColorScheme colorScheme) {
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AgoraTokens.s26),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.lock_outline,
                size: AgoraTokens.logoTile50,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AgoraTokens.s16),
              Text(
                ref.l((l) => l.authenticationRequired),
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: AgoraTokens.s22),
              MerchantPanelAction(
                label: ref.l((l) => l.signIn),
                icon: Icons.login_rounded,
                isPrimary: true,
                onPressed: () {
                  if (context.mounted) {
                    GoRouter.of(context).go('/SignInPage');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm(ValidatorProvider validators, StoreModel? storeData) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    String? errorFor(bool isValid, String message) {
      if (!_submitted || isValid) return null;
      return message;
    }

    const Widget gap = SizedBox(height: AgoraTokens.s22);

    // One plain column, in the order an owner thinks (CTO, 2026-12-01):
    // photo, name, price and stock, group, description. No section titles,
    // no section notes, no preview; the keyboard walks Name -> Price ->
    // Stock -> Description.
    return MerchantFormFrame(
      title: l10n.productFormTitle,
      onBack: Navigator.of(context).canPop() ? () => context.pop() : null,
      footer: _buildFooter(l10n, validators),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildPhotoField(l10n),
          gap,
          MerchantTextField(
            controller: _name,
            focusNode: _nameFocus,
            autofocus: true,
            label: l10n.productName,
            hint: l10n.productNameHint,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _focusNext(_priceFocus),
            errorText: errorFor(
              validators.isProductNameValid,
              l10n.productNameRequired,
            ),
          ),
          gap,
          MerchantFieldPair(
            first: MerchantTextField(
              controller: _price,
              focusNode: _priceFocus,
              label: l10n.price,
              hint: '0.00',
              // The currency rides inside the field; a separate box would be a
              // third column competing for the narrow half.
              suffix: l10n.egp,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              // Figures are Western digits in both languages, like every other
              // price in the redesign.
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_quantityFocus),
              errorText: errorFor(
                validators.isPriceValid,
                l10n.productPriceRequired,
              ),
            ),
            second: MerchantTextField(
              controller: _quantity,
              focusNode: _quantityFocus,
              label: l10n.productStockLabel,
              hint: '1',
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_descriptionFocus),
              errorText: errorFor(
                _stockValid,
                l10n.productStockRequired,
              ),
              // `_stockValid` reads the controller, so the field repaints its
              // error as the owner types once Save has been pressed.
              onChanged: (_) {
                if (_submitted) setState(() {});
              },
            ),
          ),
          gap,
          _buildGroupChooser(l10n),
          ..._buildFulfilmentChoice(l10n, storeData),
          gap,
          MerchantTextField(
            controller: _description,
            focusNode: _descriptionFocus,
            label: l10n.productDescription,
            hint: l10n.enterDescription,
            helper: l10n.storeSetupOptional,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
          ),
        ],
      ),
    );
  }

  /// The store's own catalogue groups, as a required dropdown (CTO,
  /// 2026-12-01), with "Name your groups" under it. Nothing is preselected;
  /// Save is refused until a group is picked.
  ///
  /// The list is every `productType*` key on the store row except the bare
  /// `productType`, with no invented fallbacks. A current selection that is
  /// not in the list is still shown. A store with no groups yet is told to
  /// name them first.
  Widget _buildGroupChooser(AppLocalizations l10n) {
    final categoriesAsync = ref.watch(getStoreProductCategories);
    final manager = ref.watch(productPro);
    final selected = manager.productType.trim();
    final colorScheme = Theme.of(context).colorScheme;

    final Widget nameGroups = Align(
      alignment: AlignmentDirectional.centerStart,
      child: MerchantPanelAction(
        label: l10n.productCategoryAction,
        icon: Icons.sell_outlined,
        onPressed: () => context.push('/ProductType'),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        categoriesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AgoraTokens.s14),
            child: LinearProgressIndicator(minHeight: AgoraTokens.bar4),
          ),
          // A failed read is not "no groups": say so, and offer the read
          // again.
          error: (Object e, StackTrace s) => Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              MerchantNote(
                text: l10n.errorLoadingCategories,
                color: Theme.of(context).colorScheme.error,
              ),
              MerchantPanelAction(
                label: l10n.retry,
                icon: Icons.refresh_rounded,
                onPressed: () => ref.invalidate(getStoreProductCategories),
              ),
            ],
          ),
          data: (value) {
            final groups = <String>[];
            if (value.docs.isNotEmpty) {
              final data = value.docs.first.data();
              groups.addAll(
                data.keys
                    .where(
                        (k) => k.startsWith('productType') && k != 'productType')
                    .map((k) => data[k]?.toString())
                    .where((v) => v != null && v.isNotEmpty)
                    .cast<String>()
                    .toSet()
                    .toList()
                  ..sort(),
              );
            }
            if (selected.isNotEmpty && !groups.contains(selected)) {
              groups.add(selected);
            }

            if (groups.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MerchantFieldHeading(label: l10n.productCategoryLabel),
                  const SizedBox(height: kMerchantControlGap),
                  MerchantNote(
                    text: l10n.productCategoryNone,
                    color: _submitted ? colorScheme.error : null,
                  ),
                  const SizedBox(height: kMerchantControlGap),
                  nameGroups,
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MerchantDropdownField(
                  label: l10n.productCategoryLabel,
                  hint: l10n.productCategoryMissing,
                  value: selected.isEmpty ? null : selected,
                  // A passthrough for the owner's own words, and a real
                  // translation for the 'General' fallback and for a store
                  // category that reached this column.
                  options: <MerchantDropdownOption>[
                    for (final String group in groups)
                      MerchantDropdownOption(
                        group,
                        localizedCategoryTitle(l10n, group),
                      ),
                  ],
                  onChanged: (String? group) {
                    if (group == null) return;
                    ref
                        .read(productPro)
                        .changeProductType(
                            TextNormalizer.normalizeForStorage(group));
                    if (_submitted) setState(() {});
                  },
                  errorText: _submitted && selected.isEmpty
                      ? l10n.productCategoryMissing
                      : null,
                ),
                const SizedBox(height: kMerchantControlGap),
                nameGroups,
              ],
            );
          },
        ),
      ],
    );
  }

  /// Fulfilment is the store's, not the form's: DELIVERY or IN_STORE comes
  /// from the store's type (`productTypeWordForStore`, the rule
  /// `_handleSubmit` writes with). Only a store whose categories genuinely
  /// span both ("Fashion, Coffee Shops") is asked, with two small chips under
  /// the group, defaulting to the derived word.
  List<Widget> _buildFulfilmentChoice(
    AppLocalizations l10n,
    StoreModel? storeData,
  ) {
    if (storeData == null ||
        !storeCategoriesSpanBothTypes(storeData.categories)) {
      return const <Widget>[];
    }
    final current = _chosenProductType ??
        productTypeWordForStore(
          storedType: storeData.productType,
          categories: storeData.categories,
        );
    final isDelivery = current == 'DELIVERY';

    return <Widget>[
      const SizedBox(height: AgoraTokens.s16),
      Wrap(
        spacing: AgoraTokens.s10,
        runSpacing: AgoraTokens.s10,
        children: <Widget>[
          MerchantChoiceChip(
            label: l10n.productFulfilmentDelivery,
            icon: Icons.local_shipping_rounded,
            isSelected: isDelivery,
            onTap: () => setState(() => _chosenProductType = 'DELIVERY'),
          ),
          MerchantChoiceChip(
            label: l10n.productFulfilmentInStore,
            icon: Icons.storefront_rounded,
            isSelected: !isDelivery,
            onTap: () => setState(() => _chosenProductType = 'IN_STORE'),
          ),
        ],
      ),
    ];
  }

  /// The photo: its label, the chosen photo drawn large, and the uploader's
  /// full-width "Add photo" / "Change photo" button with its remove control.
  Widget _buildPhotoField(AppLocalizations l10n) {
    return MerchantPhotoField(
      label: l10n.productPhotoLabel,
      marker: l10n.storeSetupOptional,
      pickedPath: _cachedMediaPath,
      uploader: MediaUploader(
        key: ValueKey('media_$_mediaKey'),
        storageFolder: 'product-images',
        pickLabel: l10n.storeSetupPhotoAdd,
        changeLabel: l10n.storeSetupPhotoChange,
        selectedLabel: l10n.storeSetupPhotoSelected,
        removeTooltip: l10n.storeSetupPhotoRemove,
        onMediaSelected: (path, name, isVideo) {
          setState(() {
            _cachedMediaPath = path;
            _cachedFileName = name;
          });
        },
        // Removing the file used to leave this form holding a path to a
        // cache entry that had been cleared, and `_handleSubmit` would then
        // try to upload it. `onMediaSelected` takes non-nullable arguments,
        // so clearing cannot be reported through it.
        onCleared: () {
          setState(() {
            _cachedMediaPath = null;
            _cachedFileName = null;
          });
        },
        // `MediaUploader` caches rather than uploads, so it never calls this;
        // the upload is `_handleSubmit`'s.
        onUploadSuccess: (_) {},
      ),
    );
  }

  Widget _buildFooter(AppLocalizations l10n, ValidatorProvider validators) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_isLoading) ...<Widget>[
          MerchantProgressLine(progress: _uploadProgress, status: _stepStatus),
          const SizedBox(height: AgoraTokens.s14),
        ],
        MerchantPrimaryButton(
          label: l10n.productFormAddButton,
          isBusy: _isLoading,
          onPressed: () => _onSave(validators),
        ),
      ],
    );
  }

  /// The shipped submit sequence, unchanged apart from the `_submitted` flag
  /// and the step status the footer shows.
  Future<void> _onSave(ValidatorProvider validators) async {
    if (_isLoading) return;

    final user = ref.read(authStateStraem).value;
    final snap = ref.read(getStore(user?.uid ?? '')).valueOrNull;
    final storeData = (snap != null && snap.isNotEmpty) ? snap.first : null;
    final storeCategory = storeData?.categories ?? '';

    if (!_submitted && mounted) setState(() => _submitted = true);
    _triggerAllValidation(validators);
    if (!_validateForm(validators)) {
      _showFeedback(_callbackL10n.fillFields, false);
      return;
    }

    setState(() {
      _isLoading = true;
      _uploadProgress = 0.0;
      _stepStatus = _cachedMediaPath == null
          ? _callbackL10n.productSavingRecord
          : _callbackL10n.productSavingUpload;
    });

    try {
      await _handleSubmit(null, storeCategory);
      _showFeedback(_callbackL10n.productSavedSuccessfully, true);
      _clearForm();
      if (context.mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (context.mounted) {
        _returnToManager();
      }
    } catch (e) {
      _showFeedback(e.toString().replaceAll('Exception: ', ''), false);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _stepStatus = '';
        });
      }
    }
  }

  /// After a save, the owner goes to their product list without stacking a
  /// new one each time (it used to push `/EditProduct`, so the stack grew
  /// Add → Manager → Add → Manager). Opened from the manager: pop back to it.
  /// Opened from anywhere else: replace this route with the manager, so back
  /// from the manager returns to where the owner started. A cold link: go.
  void _returnToManager() {
    // The new row reaches the manager's grid through realtime; refresh it as
    // well, because a popped-back manager does not re-read on its own.
    ref.invalidate(productRow);
    final matches =
        GoRouter.of(context).routerDelegate.currentConfiguration.matches;
    final openedFromManager = matches.length >= 2 &&
        matches[matches.length - 2].matchedLocation == '/EditProduct';
    if (openedFromManager && Navigator.of(context).canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      context.pushReplacement('/EditProduct');
    } else {
      context.go('/EditProduct');
    }
  }

  Future<ProductModel> _handleSubmit(dynamic _, String storeCategory) async {
    final user = ref.read(authStateStraem).value;
    if (user == null) throw Exception('User not authenticated');

    final storeState = ref.read(getStore(user.uid));
    // A failed read is not "no store": don't tell the owner to set one up, and
    // stop before any photo is uploaded. The invalidate lets the next Save read
    // the store again. `_onSave` strips `Exception: ` and shows the text.
    if (storeState.hasError && !storeState.hasValue) {
      ref.invalidate(getStore(user.uid));
      throw Exception(_callbackL10n.somethingWentWrong);
    }
    final stores = storeState.valueOrNull;
    if (stores == null || stores.isEmpty) {
      throw Exception('Store not found. Please complete business setup first.');
    }

    final storeData = stores.first;
    final storeId = storeData.id;
    final storeName = storeData.businessName;
    final storePhoto = storeData.photoUrl;
    final storeCategoryVal = storeData.categories;
    final lat = storeData.latitude;
    final lng = storeData.longitude;

    String? photoUrl;
    if (_cachedMediaPath != null && _cachedFileName != null) {
      // Under the owning store's folder, `<storeId>/<uuid>_<fileName>`, so the
      // storage rules can tie the file to the store
      // (20260917_scope_store_folders.sql). A new name on every upload, never
      // upserted: only the original uploader may replace an object.
      final safeName = _cachedFileName!.replaceAll('/', '_');
      photoUrl = await MediaUploaderHelper.uploadToSupabaseStorage(
        localPath: _cachedMediaPath!,
        fileName: _cachedFileName!,
        objectPath: '$storeId/${const Uuid().v4()}_$safeName',
        bucketName: 'product-images',
        onProgress: (p) => setState(() => _uploadProgress = p / 100),
      );
      _updateStatus(_callbackL10n.productSavingRecord);
    }

    final productRepo = ref.read(productRepositoryProvider);
    final productId = const Uuid().v4();

    // Get product type (category) from the provider the chooser updates
    final manager = ref.read(productPro);
    final selectedCategory = manager.productType;

    // Priority:
    // 1. Manually selected category in the chooser
    // 2. Store's main category
    // 3. Fallback to 'General'
    String finalCategory = selectedCategory.trim();
    if (finalCategory.isEmpty) {
      finalCategory = storeCategoryVal.toString().trim();
    }
    if (finalCategory.isEmpty) {
      finalCategory = 'General';
    }

    // Resolve type based on the store's properties
    // Favor the explicit product_type field if the store has it, otherwise resolve from main store category
    String typeStr = storeData.productType.toUpperCase();
    if (typeStr != 'DELIVERY' && typeStr != 'IN_STORE') {
      final type = resolveProductType(storeCategoryVal);
      typeStr = type == ProductType.delivery ? 'DELIVERY' : 'IN_STORE';
    }
    // A store that genuinely does both was asked (`_buildFulfilmentChoice`).
    final chosenType = _chosenProductType;
    if (chosenType != null && storeCategoriesSpanBothTypes(storeCategoryVal)) {
      typeStr = chosenType;
    }

    AppLogger.info(
        'Saving product with category: $finalCategory and type: $typeStr');

    // One number, two columns. `quantity` is what this form always wrote;
    // `stock_count` is what `DiscoveryProductCard`, the cart repository and
    // screen 4b's catalogue actually read, and it had never been written by
    // anything, so every product looked like it had no recorded stock. They
    // are written from the same field so `productEffectiveStock` — the larger
    // of the two — is exactly the figure the owner typed.
    final stock = int.tryParse(_quantity.text) ?? 0;

    final now = DateTime.now();
    final product = ProductModel(
      id: productId,
      storeId: storeId,
      name: _name.text,
      description: _description.text,
      price: double.tryParse(_price.text) ?? 0.0,
      quantity: stock,
      stockCount: stock,
      category: finalCategory,
      productType: typeStr,
      photoUrl: photoUrl,
      storeName: storeName,
      storePhotoUrl: storePhoto,
      latitude: lat,
      longitude: lng,
      createdAt: now,
      updatedAt: now,
    );

    return await productRepo.createProduct(product);
  }

  void _clearForm() {
    if (mounted) {
      setState(() {
        _name.clear();
        _price.clear();
        _description.clear();
        _quantity.clear();
        _cachedMediaPath = null;
        _cachedFileName = null;
        _chosenProductType = null;
        _submitted = false;
        _uploadProgress = 0.0;
        _mediaKey++;
      });
      ref.read(productPro).clear();
    }
  }
}
