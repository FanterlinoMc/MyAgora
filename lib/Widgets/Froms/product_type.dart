// DIRECTION CONTRACT — naming the store's own catalogue groups. Routed at
// `/ProductType`, and reached automatically by `_AddProductRouteGate` when an
// owner opens `/AddProduct` with no groups named yet. Pushed from the product
// manager's group row and the add form's empty group chooser.
//
// THERE IS NO SPEC SCREEN FOR THIS either; it extends the system through the
//   shared parts in `merchant_form_parts.dart`.
//
// WHAT THESE FOUR WORDS ARE. They are written to `stores.product_type0..3` and
//   they are the store's own filing: the tabs in the product manager, and the
//   value `products.category` is set to when a product is listed. They are NOT
//   the store's category, and they do not decide fulfilment — the panel here
//   says so, because the screen this replaced showed a DELIVERY / IN_STORE
//   badge directly above these four fields with nothing explaining that the
//   badge was a readout of a different setting entirely.
//
// A REPAIR, NOT A RESTYLE. A returning owner could not save this screen. The
//   load populates the four controllers and the provider but never told
//   [ValidatorProvider], whose `productType0` starts `false` — so an owner
//   looking at their own pre-filled categories, changing nothing, pressed Save
//   and was told "Please enter at least one category". The load now validates
//   what it populated, the way the store setup step's `_syncAllToValidators`
//   does, and a `ref.listen` covers the case where the categories arrive after
//   the first frame (the original read them once, in a post-frame callback,
//   and if the stream had not resolved by then nothing was ever populated).
//
// ALSO REMOVED: "Step 3 of 3: Product Categories". Onboarding is two steps and
//   this screen is not one of them — it is not in the onboarding branch of the
//   router at all. Claiming to be step 3 of a 3-step flow was simply untrue.
//
// AFTER A SAVE (2026-11-30). This used to `go('/Dashboard')`, which wiped the
//   stack: an owner sent here by the `/AddProduct` gate landed on Insights
//   instead of the add form, and one who came from the manager lost it. Now
//   `_leaveAfterSave`: at the gate it refreshes `getStore` so the gate rebuilds
//   into the add form; pushed, it pops back; on a cold link it opens the
//   manager.
//
// THE MODEL PANEL reads the owner's store (`dashboardStoreProvider`), not the
//   store form's `selectedCategoryProvider`, which is null unless that form
//   ran this session, so every store was told "delivery".
//
// WHAT WAS NOT TOUCHED: `createProductType`, the invalidation of
//   `getStoreProductCategories`, the per-field normalisation through
//   `TextNormalizer`, and `validateProductType`'s own index rules (0 required,
//   1–3 optional).
//
// WIDTHS: the frame owns them. The four fields used to be a hard
//   `MyTextfiled(width: 400)`, which overflows a 320 viewport by 116 before
//   the page inset is counted; they are now full-width in the capped column.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/helpers/streams_providers.dart'
    hide selectedCategoryProvider;

import '../../Models/store.dart';
import '../../core/utils/store_type_resolver.dart' as resolver;
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/text_normalizer.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/validator_provider.dart';
import '../../ui/pages/explore/category_theme.dart';
import '../../ui/store/components/dashboard_data.dart';
import '../design_tokens.dart';
import 'merchant_form_parts.dart';

class ProductType extends ConsumerStatefulWidget {
  const ProductType({super.key});

  @override
  ConsumerState<ProductType> createState() => _ProductTypeState();
}

class _ProductTypeState extends ConsumerState<ProductType> {
  final TextEditingController _productTypeController0 = TextEditingController();
  final TextEditingController _productTypeController1 = TextEditingController();
  final TextEditingController _productTypeController2 = TextEditingController();
  final TextEditingController _productTypeController3 = TextEditingController();

  final FocusNode _focus0 = FocusNode();
  final FocusNode _focus1 = FocusNode();
  final FocusNode _focus2 = FocusNode();
  final FocusNode _focus3 = FocusNode();

  bool _isLoading = false;

  /// True once the owner has pressed Save. Field errors are shown only after
  /// that, for the reason the store setup step gives.
  bool _submitted = false;

  /// True once the stored groups have been read into the controllers, so the
  /// listener below cannot overwrite typing.
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // Pre-populate with existing categories if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExistingCategories();
    });
  }

  Future<void> _loadExistingCategories() async {
    if (_loaded) return;
    final categoriesAsync = ref.read(getStoreProductCategories);
    final snapshot = categoriesAsync.valueOrNull;
    if (snapshot != null && snapshot.docs.isNotEmpty) {
      final data = snapshot.docs.first.data();
      setState(() {
        _loaded = true;
        _productTypeController0.text = data['productType0'] ?? '';
        _productTypeController1.text = data['productType1'] ?? '';
        _productTypeController2.text = data['productType2'] ?? '';
        _productTypeController3.text = data['productType3'] ?? '';

        // Also update the provider
        final product = ref.read(productTypePro);
        product.changeProductType0(_productTypeController0.text);
        product.changeProductType1(_productTypeController1.text);
        product.changeProductType2(_productTypeController2.text);
        product.changeProductType3(_productTypeController3.text);
      });

      // …and the validators. Without this the form refused to save categories
      // the owner could see in front of them: `isProductType0Valid` starts
      // false and only a keystroke ever set it.
      _syncValidators();
    }
  }

  void _syncValidators() {
    final validators = ref.read(validatorProvider);
    validators.validateProductType(_productTypeController0.text, 0);
    validators.validateProductType(_productTypeController1.text, 1);
    validators.validateProductType(_productTypeController2.text, 2);
    validators.validateProductType(_productTypeController3.text, 3);
  }

  void _showFeedback(BuildContext context, String message, bool isSuccess) {
    if (isSuccess) {
      SnackBarHelper.success(context, message);
    } else {
      SnackBarHelper.error(context, message);
    }
  }

  void _clearForm() {
    _productTypeController0.clear();
    _productTypeController1.clear();
    _productTypeController2.clear();
    _productTypeController3.clear();
  }

  @override
  void dispose() {
    _productTypeController0.dispose();
    _productTypeController1.dispose();
    _productTypeController2.dispose();
    _productTypeController3.dispose();
    _focus0.dispose();
    _focus1.dispose();
    _focus2.dispose();
    _focus3.dispose();
    super.dispose();
  }

  void _focusNext(FocusNode node) {
    if (!mounted) return;
    FocusScope.of(context).requestFocus(node);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final product = ref.watch(productTypePro);
    final validators = ref.watch(validatorProvider);

    // The stored groups may resolve after the first frame; the post-frame read
    // in `initState` would then find nothing and the owner would be shown an
    // empty form over categories they had already named.
    ref.listen(getStoreProductCategories, (previous, next) {
      if (!_loaded && next.hasValue) {
        _loadExistingCategories();
      }
    });

    // The stored groups could not be read and none were loaded: the fields
    // below would be an empty form over groups the owner already named, and
    // Save would overwrite all four with it. Say so, offer the read again, and
    // `_onSave` refuses until it succeeds (the listener above then fills in).
    final bool categoriesFailed =
        !_loaded && ref.watch(getStoreProductCategories).hasError;

    String? errorFor(bool isValid) {
      if (!_submitted || isValid) return null;
      return l10n.productTypesTooShort;
    }

    return MerchantFormFrame(
      title: l10n.productTypesTitle,
      subtitle: l10n.productTypesSubtitle,
      // Pushed from the manager and the add form, so a back arrow whenever
      // there is somewhere to go back to (at the `/AddProduct` gate it leaves
      // the add form, which is what back means there too).
      onBack: Navigator.of(context).canPop() ? () => context.pop() : null,
      footer: _buildFooter(l10n, validators),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantSection(
            title: l10n.productTypesSection,
            note: l10n.productTypesSectionNote,
            showRule: false,
            children: <Widget>[
              if (categoriesFailed) ...<Widget>[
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
              MerchantTextField(
                controller: _productTypeController0,
                focusNode: _focus0,
                label: l10n.productTypesSlotFirst,
                hint: l10n.productTypesHintFirst,
                helper: l10n.storeSetupRequired,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _focusNext(_focus1),
                errorText: errorFor(validators.isProductType0Valid),
                onChanged: (String value) {
                  final normalizedName =
                      TextNormalizer.normalizeForStorage(value);
                  product.changeProductType0(normalizedName);
                  validators.validateProductType(value, 0);
                },
              ),
              MerchantTextField(
                controller: _productTypeController1,
                focusNode: _focus1,
                label: l10n.productTypesSlotSecond,
                hint: l10n.productTypesHintSecond,
                helper: l10n.storeSetupOptional,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _focusNext(_focus2),
                errorText: errorFor(validators.isProductType1Valid),
                onChanged: (String value) {
                  final normalizedName =
                      TextNormalizer.normalizeForStorage(value);
                  product.changeProductType1(normalizedName);
                  validators.validateProductType(value, 1);
                },
              ),
              MerchantTextField(
                controller: _productTypeController2,
                focusNode: _focus2,
                label: l10n.productTypesSlotThird,
                hint: l10n.productTypesHintThird,
                helper: l10n.storeSetupOptional,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _focusNext(_focus3),
                errorText: errorFor(validators.isProductType2Valid),
                onChanged: (String value) {
                  final normalizedName =
                      TextNormalizer.normalizeForStorage(value);
                  product.changeProductType2(normalizedName);
                  validators.validateProductType(value, 2);
                },
              ),
              MerchantTextField(
                controller: _productTypeController3,
                focusNode: _focus3,
                label: l10n.productTypesSlotFourth,
                hint: l10n.productTypesHintFourth,
                helper: l10n.storeSetupOptional,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => FocusScope.of(context).unfocus(),
                errorText: errorFor(validators.isProductType3Valid),
                onChanged: (String value) {
                  final normalizedName =
                      TextNormalizer.normalizeForStorage(value);
                  product.changeProductType3(normalizedName);
                  validators.validateProductType(value, 3);
                },
              ),
            ],
          ),
          MerchantSection(
            title: l10n.productFulfilmentLabel,
            children: <Widget>[_buildModelPanel(l10n)],
          ),
        ],
      ),
    );
  }

  /// What the store's *category* decides, stated where an owner naming groups
  /// might otherwise assume these four words decide it.
  ///
  /// The readout is the rule `AddProduct._handleSubmit` writes with: the
  /// owner's store's own `product_type` when it holds one of the two words,
  /// otherwise `resolveProductType` of the store's category. The store is the
  /// owner's own (`dashboardStoreProvider`). Until it is known, only the note
  /// is drawn: no fulfilment is claimed that was not read.
  Widget _buildModelPanel(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;
    final StoreModel? store = ref.watch(dashboardStoreProvider).valueOrNull;
    if (store == null) {
      return MerchantPanel(
        child: MerchantNote(text: l10n.productTypesModelNote),
      );
    }
    final category = store.categories;
    final storedType = store.productType.toUpperCase();
    final isDelivery = storedType == 'DELIVERY' ||
        (storedType != 'IN_STORE' &&
            resolver.resolveProductType(category) ==
                resolver.ProductType.delivery);

    return MerchantPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantPanelHeader(
            icon: isDelivery
                ? Icons.local_shipping_rounded
                : Icons.storefront_rounded,
            title: isDelivery
                ? l10n.productTypesModelDelivery
                : l10n.productTypesModelInStore,
            // The two states used to be raw `Colors.blue` and `Colors.orange`,
            // neither of which is in the system and neither of which is legible
            // in both themes.
            tint: colorScheme.primary,
          ),
          if (category.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            Text(
              localizedCategoryTitle(l10n, category),
              style: ref
                  .localizedStyle(kMerchantLabelStyle)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ],
          const SizedBox(height: 6),
          MerchantNote(text: l10n.productTypesModelNote),
        ],
      ),
    );
  }

  Widget _buildFooter(AppLocalizations l10n, ValidatorProvider validators) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MerchantPrimaryButton(
          label: l10n.productTypesSaveAction,
          isBusy: _isLoading,
          onPressed: () => _onSave(l10n, validators),
        ),
        // "Next: list your first product" is true only at the `/AddProduct`
        // gate, where a save rebuilds the route into the add form.
        if (!_isLoading && _atAddProductGate()) ...<Widget>[
          const SizedBox(height: kMerchantControlGap),
          Align(
            alignment: Alignment.center,
            child: MerchantNote(text: l10n.productTypesNextStep),
          ),
        ],
      ],
    );
  }

  /// The shipped save sequence, unchanged apart from the `_submitted` flag and
  /// the localised wording.
  Future<void> _onSave(
      AppLocalizations l10n, ValidatorProvider validators) async {
    if (_isLoading) return;

    // `createProductType` writes all four `productType*` columns from what is
    // typed here. With the stored groups unread, that would replace them.
    if (!_loaded && ref.read(getStoreProductCategories).hasError) {
      _showFeedback(context, l10n.errorLoadingCategories, false);
      return;
    }

    if (!_submitted && mounted) setState(() => _submitted = true);
    _syncValidators();

    if (!_validateForm(validators)) {
      _showFeedback(context, l10n.productTypesAtLeastOne, false);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final product = ref.read(productTypePro);
      await product.createProductType();
      if (context.mounted) {
        _showFeedback(context, l10n.productTypesSaved, true);
      }
      _clearForm();
      if (context.mounted) {
        ref.invalidate(getStoreProductCategories);
        _leaveAfterSave();
      }
    } catch (e) {
      if (context.mounted) {
        _showFeedback(context, l10n.productTypesSaveFailed, false);
      }
    } finally {
      if (context.mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// True when this screen is drawn by `_AddProductRouteGate` (router.dart)
  /// in place of the add form, rather than pushed at `/ProductType`.
  bool _atAddProductGate() {
    try {
      return GoRouterState.of(context).uri.path == '/AddProduct';
    } catch (_) {
      return false;
    }
  }

  /// Where a saved owner goes. At the gate: nowhere; `getStore` is refreshed
  /// (it never refreshes itself), and the gate watching it rebuilds into the
  /// add form the owner asked for. Pushed (from the manager or the add form):
  /// back there; both read `getStoreProductCategories`, invalidated by the
  /// caller. A cold link with nothing beneath: the product manager.
  void _leaveAfterSave() {
    if (!mounted) return;
    if (_atAddProductGate()) {
      ref.invalidate(getStore);
      return;
    }
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/EditProduct');
    }
  }

  bool _validateForm(ValidatorProvider validators) {
    return validators.isProductType0Valid &&
        validators.isProductType1Valid &&
        validators.isProductType2Valid &&
        validators.isProductType3Valid;
  }
}
