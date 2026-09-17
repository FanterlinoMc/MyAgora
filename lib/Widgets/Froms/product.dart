// DIRECTION CONTRACT — listing a product. Reached at `/AddProduct` through
// `_AddProductRouteGate`, which sends an owner with no store to business setup
// and an owner with no catalogue groups to `ProductType` first.
//
// THERE IS NO SPEC SCREEN FOR THIS. The specification is 26 screens and none
//   of them is an add-product form, so this extends the system rather than
//   transcribing a frame. It follows the store setup step rebuilt this week —
//   the same field, section rhythm, required marker, media panel and pinned
//   footer — through the shared parts in `merchant_form_parts.dart`. See that
//   file's header for why those parts are themed rather than lifted from the
//   onboarding canvas.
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
//   · FULFILMENT IS SHOWN, NOT ASKED. `_handleSubmit` derives DELIVERY or
//     IN_STORE from the store, never from this form, and that is what decides
//     whether the thing travels to an address. So the form states the answer
//     and where it came from instead of offering a control that does nothing.
//     The chooser it replaced (`ProDrop`) invented three categories —
//     'General', 'New Arrivals', 'Featured' — for a store with none; this
//     shows the honest empty state and a way to fix it.
//
// WHAT WAS NOT TOUCHED: the data path. The auth gate, the `getStore` listener
//   that pre-selects the store's category, `_triggerAllValidation` and its
//   exact validator keys, `_validateForm`, the whole of `_handleSubmit` (store
//   lookup, media upload, category fallback chain, product-type resolution,
//   `createProduct`), `_clearForm`, and the push to `/EditProduct` are the same
//   code in the same order. Two repairs are called out at their sites: stock,
//   above, and a removed photo that was never reported back to this form.
//
// WIDTHS: the frame owns them; see `merchant_form_parts.dart`. The one row
//   that could overflow here is price beside stock, and `MerchantFieldPair`
//   stacks it below 336 — so at 320 (284 of content) the two are full-width
//   rather than 110px each.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Models/product.dart';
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

  final TextEditingController _offerController = TextEditingController();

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
  bool _hasOffer = false;
  double _uploadProgress = 0.0;
  String _stepStatus = '';

  int _mediaKey = 0;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _offerController.dispose();
    _nameFocus.dispose();
    _descriptionFocus.dispose();
    _priceFocus.dispose();
    _quantityFocus.dispose();
    super.dispose();
  }

  bool _validateForm(ValidatorProvider validators) {
    return validators.isProductNameValid &&
        validators.isDescriptionValid &&
        validators.isPriceValid &&
        _stockValid;
  }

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

        // Sync product category with store category if empty. Unchanged.
        ref.listen(getStore(user?.uid ?? ''), (previous, next) {
          final nextStores = next.valueOrNull;
          if (nextStores != null && nextStores.isNotEmpty) {
            final storeData = nextStores.first;
            final storeCategory = storeData.categories;
            if (storeCategory.isNotEmpty &&
                ref.read(productPro).productType.isEmpty) {
              // Defer to avoid MouseTracker re-entrancy issues
              Future.microtask(() {
                if (context.mounted) {
                  ref.read(productPro).changeProductType(storeCategory);
                }
              });
            }
          }
        });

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
              data: (_) => _buildForm(validators),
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

  Widget _buildForm(ValidatorProvider validators) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    String? errorFor(bool isValid, String message) {
      if (!_submitted || isValid) return null;
      return message;
    }

    return MerchantFormFrame(
      title: l10n.productFormTitle,
      subtitle: l10n.productFormSubtitle,
      onBack: Navigator.of(context).canPop() ? () => context.pop() : null,
      footer: _buildFooter(l10n, validators),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantSection(
            title: l10n.productSectionBasics,
            note: l10n.productSectionBasicsNote,
            showRule: false,
            children: <Widget>[
              MerchantTextField(
                controller: _name,
                focusNode: _nameFocus,
                label: l10n.productName,
                hint: l10n.productNameHint,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _focusNext(_descriptionFocus),
                errorText: errorFor(
                  validators.isProductNameValid,
                  l10n.productNameRequired,
                ),
                onChanged: (_) {
                  // Submission reads the controllers; nothing to normalise
                  // here. Unchanged from the shipped form.
                },
              ),
              MerchantTextField(
                controller: _description,
                focusNode: _descriptionFocus,
                label: l10n.productDescription,
                hint: l10n.enterDescription,
                maxLines: 3,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _focusNext(_priceFocus),
                errorText: errorFor(
                  validators.isDescriptionValid,
                  l10n.pleaseEnterDescription,
                ),
                onChanged: (_) {},
              ),
            ],
          ),
          MerchantSection(
            title: l10n.productSectionPricing,
            note: l10n.productSectionPricingNote,
            children: <Widget>[
              MerchantFieldPair(
                first: MerchantTextField(
                  controller: _price,
                  focusNode: _priceFocus,
                  label: l10n.price,
                  hint: '0.00',
                  // The currency rides inside the field; a separate box would
                  // be a third column competing for the narrow half.
                  suffix: l10n.egp,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  // Figures are Western digits in both languages, like every
                  // other price in the redesign.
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
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  errorText: errorFor(
                    _stockValid,
                    l10n.productStockRequired,
                  ),
                  // `_stockValid` reads the controller, so the field repaints
                  // its error as the owner types once Save has been pressed.
                  onChanged: (_) {
                    if (_submitted) setState(() {});
                  },
                ),
              ),
              MerchantNote(text: l10n.productStockNote),
            ],
          ),
          MerchantSection(
            title: l10n.productSectionCategory,
            note: l10n.productSectionCategoryNote,
            children: <Widget>[
              _buildGroupChooser(l10n),
              _buildFulfilmentNote(l10n),
            ],
          ),
          MerchantSection(
            title: l10n.productSectionMedia,
            note: l10n.productSectionMediaNote,
            children: <Widget>[_buildMediaPanel(l10n)],
          ),
          MerchantSection(
            title: l10n.productSectionOffer,
            note: l10n.productSectionOfferNote,
            children: <Widget>[_buildOfferPanel(l10n)],
          ),
        ],
      ),
    );
  }

  /// The store's own catalogue groups, as chips.
  ///
  /// The list is the same one `ProDrop` read — every `productType*` key on the
  /// store row except the bare `productType` — minus its invented fallbacks. A
  /// current selection that is not in the list is still shown, so a product
  /// pre-filed under the store's main category does not appear unselected.
  Widget _buildGroupChooser(AppLocalizations l10n) {
    final categoriesAsync = ref.watch(getStoreProductCategories);
    final manager = ref.watch(productPro);
    final selected = manager.productType.trim();

    return categoriesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AgoraTokens.s14),
        child: LinearProgressIndicator(minHeight: AgoraTokens.bar4),
      ),
      // A failed read is not "no groups": say so, and offer the read again,
      // rather than the raw exception text this branch used to print.
      error: (Object e, StackTrace s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantNote(
            text: l10n.errorLoadingCategories,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: kMerchantControlGap),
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
                .where((k) => k.startsWith('productType') && k != 'productType')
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

        final missing = _submitted && selected.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MerchantFieldHeading(
              label: l10n.productCategoryLabel,
              marker: selected.isEmpty ? l10n.storeSetupRequired : null,
              isMissing: missing,
            ),
            const SizedBox(height: kMerchantControlGap),
            if (groups.isEmpty) ...<Widget>[
              // No invented groups. `ProDrop` filled this gap with 'General',
              // 'New Arrivals' and 'Featured', which the store had never said.
              MerchantNote(text: l10n.productCategoryNone),
              const SizedBox(height: kMerchantControlGap),
              MerchantPanelAction(
                label: l10n.productCategoryAction,
                icon: Icons.sell_outlined,
                onPressed: () => context.push('/ProductType'),
              ),
            ] else
              Wrap(
                spacing: AgoraTokens.s10,
                runSpacing: AgoraTokens.s10,
                children: <Widget>[
                  for (final String group in groups)
                    MerchantChoiceChip(
                      // A passthrough for the owner's own words, and a real
                      // translation for the 'General' fallback and for a store
                      // category that reached this column.
                      label: localizedCategoryTitle(l10n, group),
                      isSelected: group == selected,
                      onTap: () => ref.read(productPro).changeProductType(
                            TextNormalizer.normalizeForStorage(group),
                          ),
                    ),
                ],
              ),
            if (missing) ...<Widget>[
              const SizedBox(height: kMerchantControlGap),
              MerchantNote(
                text: l10n.productCategoryMissing,
                color: Theme.of(context).colorScheme.error,
              ),
            ],
          ],
        );
      },
    );
  }

  /// What this product's fulfilment will be, and what set it.
  ///
  /// The same two lines `_handleSubmit` runs: the store's own `product_type`
  /// when it holds one of the two words, otherwise `resolveProductType` of the
  /// store's category. Stated rather than offered, because nothing on this form
  /// can change it.
  Widget _buildFulfilmentNote(AppLocalizations l10n) {
    final user = ref.watch(authStateStraem).value;
    // `valueOrNull`: a failed store read draws no readout instead of throwing.
    final stores = ref.watch(getStore(user?.uid ?? '')).valueOrNull;
    final storeData =
        (stores != null && stores.isNotEmpty) ? stores.first : null;
    if (storeData == null) return const SizedBox.shrink();

    final storeCategory = storeData.categories;
    String typeStr = storeData.productType.toUpperCase();
    if (typeStr != 'DELIVERY' && typeStr != 'IN_STORE') {
      final type = resolveProductType(storeCategory);
      typeStr = type == ProductType.delivery ? 'DELIVERY' : 'IN_STORE';
    }
    final isDelivery = typeStr == 'DELIVERY';

    return MerchantPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantPanelHeader(
            icon: isDelivery
                ? Icons.local_shipping_rounded
                : Icons.storefront_rounded,
            title: l10n.productFulfilmentLabel,
            tint: AgoraTokens.accentOn(context),
          ),
          const SizedBox(height: kMerchantControlGap),
          Text(
            isDelivery
                ? l10n.productFulfilmentDelivery
                : l10n.productFulfilmentInStore,
            style: ref.localizedStyle(AgoraTokens.title15).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
          const SizedBox(height: 6),
          MerchantNote(
            text: l10n.productFulfilmentFromStore.replaceAll(
              '{category}',
              localizedCategoryTitle(l10n, storeCategory),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaPanel(AppLocalizations l10n) {
    final hasMedia = _cachedMediaPath != null;

    return MerchantPanel(
      borderColor: hasMedia ? AgoraTokens.accent : null,
      borderWidth: hasMedia ? AgoraTokens.focusRingWidth : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantPanelHeader(
            icon: hasMedia
                ? Icons.check_circle_rounded
                : Icons.add_photo_alternate_outlined,
            title: l10n.productSectionMedia,
            tint: hasMedia
                ? AgoraTokens.accentOn(context)
                : Theme.of(context).colorScheme.onSurfaceVariant,
            marker: hasMedia ? null : l10n.storeSetupOptional,
          ),
          const SizedBox(height: kMerchantControlGap),
          MerchantNote(text: l10n.productMediaOptionalNote),
          MediaUploader(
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
            // cache entry that had been cleared, and `_handleSubmit` would
            // then try to upload it. `onMediaSelected` takes non-nullable
            // arguments, so clearing cannot be reported through it.
            onCleared: () {
              setState(() {
                _cachedMediaPath = null;
                _cachedFileName = null;
              });
            },
            // `MediaUploader` caches rather than uploads, so it never calls
            // this; the upload is `_handleSubmit`'s. The shipped form stored
            // the URL here and read it nowhere.
            onUploadSuccess: (_) {},
          ),
        ],
      ),
    );
  }

  Widget _buildOfferPanel(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;

    return MerchantPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.productOfferToggle,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 4),
                    MerchantNote(text: l10n.productOfferToggleNote),
                  ],
                ),
              ),
              const SizedBox(width: kMerchantControlGap),
              Switch(
                value: _hasOffer,
                // Set through WidgetStateProperty rather than `activeColor`,
                // which is deprecated on this Flutter. The thumb on a filled
                // accent track is navy, never white — see [AgoraTokens.onAccent].
                thumbColor: WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                          ? AgoraTokens.onAccent
                          : colorScheme.onSurfaceVariant,
                ),
                trackColor: WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                          ? AgoraTokens.accent
                          : colorScheme.surfaceContainerHighest,
                ),
                trackOutlineColor: WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                          ? AgoraTokens.accent
                          : AgoraTokens.hairlineOn(context),
                ),
                onChanged: (bool v) => setState(() => _hasOffer = v),
              ),
            ],
          ),
          if (_hasOffer) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            MerchantTextField(
              controller: _offerController,
              label: l10n.productOfferTextLabel,
              hint: l10n.productOfferTextHint,
            ),
          ],
        ],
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
          label: l10n.saveProduct,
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
        context.push('/EditProduct');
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
      hasOffer: _hasOffer,
      offerText: _offerController.text,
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
        _offerController.clear();
        _cachedMediaPath = null;
        _cachedFileName = null;
        _hasOffer = false;
        _submitted = false;
        _uploadProgress = 0.0;
        _mediaKey++;
      });
      ref.read(productPro).clear();
    }
  }
}
