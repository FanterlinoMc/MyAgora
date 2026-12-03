// DIRECTION CONTRACT — the store's own product groups. Routed at
// `/ProductType`, and reached automatically by `_AddProductRouteGate` when an
// owner opens `/AddProduct` with no groups yet. Pushed from the product
// manager's group row and the group dropdown of both product forms.
//
// THERE IS NO SPEC SCREEN FOR THIS; it extends the system through the shared
//   parts in `merchant_form_parts.dart`.
//
// GROUPS ARE RECORDS (CTO, 2026-12-02: "changing or editing the groups should
//   be applied to the whole products under that group"). This was four text
//   boxes saved onto the store row, and a rename left the products behind.
//   Now each group is a row with its own Rename and Delete, saved at once by a
//   server function that carries its products along (`ProductGroupRepository`).
//   A group with products asks where they go before it is deleted. The last
//   group cannot be deleted. At most 20.
//
// THERE IS NO SAVE BUTTON, because nothing here waits to be saved. "Done"
//   leaves (`_leave`): at the gate it refreshes `getStore` so the gate rebuilds
//   into the add form; pushed, it pops; on a cold link it opens the manager.
//
// NAMES are title-cased like before (`TextNormalizer`), because the storefront
//   prints its tabs that way.
//
// THE MODEL PANEL says the groups do not decide fulfilment. It reads the
//   owner's store (`dashboardStoreProvider`).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/helpers/streams_providers.dart'
    hide selectedCategoryProvider;

import '../../Models/store.dart';
import '../../core/utils/store_type_resolver.dart' as resolver;
import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/text_normalizer.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/repository_providers.dart';
import '../../services/event_bus/app_event_bus.dart';
import '../../services/supabase/database/repositories/product_group_repository.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import '../../ui/pages/explore/category_theme.dart';
import '../../ui/store/components/dashboard_data.dart';
import '../design_tokens.dart';
import 'merchant_form_parts.dart';

final _groupRepositoryProvider =
    Provider<ProductGroupRepository>((ref) => ProductGroupRepository());

/// The signed-in owner's store id and its groups; null when they have none.
final _ownerGroupsProvider = FutureProvider.autoDispose<
    ({String storeId, List<ProductGroup> groups})?>((ref) async {
  final userId = ref.watch(authStateStraem).valueOrNull?.uid;
  if (userId == null) return null;
  final stores =
      await ref.watch(storeRepositoryProvider).getOwnerStores(userId);
  if (stores.isEmpty) return null;
  final storeId = stores.first.id;
  return (
    storeId: storeId,
    groups: await ref.watch(_groupRepositoryProvider).getGroups(storeId),
  );
});

class ProductType extends ConsumerStatefulWidget {
  const ProductType({super.key});

  @override
  ConsumerState<ProductType> createState() => _ProductTypeState();
}

class _ProductTypeState extends ConsumerState<ProductType> {
  final TextEditingController _newName = TextEditingController();

  /// Shown under the new-group field.
  String? _newNameError;

  /// One change at a time; every control is off while it runs.
  bool _busy = false;

  @override
  void dispose() {
    _newName.dispose();
    super.dispose();
  }

  String _messageFor(AppLocalizations l10n, Object error) =>
      switch (ProductGroupRepository.refusalOf(error)) {
        ProductGroupRefusal.nameLength => l10n.productGroupsNameLength,
        ProductGroupRefusal.nameTaken => l10n.productGroupsNameTaken,
        ProductGroupRefusal.limit =>
          l10n.productGroupsLimit(latinInt(ProductGroupRepository.maxGroups)),
        ProductGroupRefusal.other => l10n.productTypesSaveFailed,
      };

  /// Runs one change, then re-reads everything that shows groups. Returns the
  /// message of what went wrong, or null.
  Future<String?> _change(
    AppLocalizations l10n,
    String storeId,
    Future<void> Function(ProductGroupRepository repo) change,
  ) async {
    if (_busy) return l10n.productTypesSaveFailed;
    setState(() => _busy = true);
    String? problem;
    try {
      await change(ref.read(_groupRepositoryProvider));
    } catch (e) {
      AppLogger.error('Product group change failed: $e');
      problem = _messageFor(l10n, e);
    }
    if (!mounted) return problem;
    setState(() => _busy = false);
    // After a failure too: another device may have changed the list.
    ref.invalidate(_ownerGroupsProvider);
    ref.invalidate(getStoreProductCategories);
    ref.read(eventBusProvider).emit(StoreUpdatedEvent(storeId));
    return problem;
  }

  Future<void> _add(AppLocalizations l10n, String storeId) async {
    if (_busy) return;
    final name = TextNormalizer.normalizeForStorage(_newName.text);
    if (name.length < ProductGroupRepository.minNameLength) {
      setState(() => _newNameError = l10n.productGroupsNameLength);
      return;
    }
    final problem =
        await _change(l10n, storeId, (repo) => repo.add(storeId, name));
    if (!mounted) return;
    if (problem == null) _newName.clear();
    setState(() => _newNameError = problem);
  }

  Future<void> _rename(
      AppLocalizations l10n, String storeId, ProductGroup group) async {
    final typed = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(group: group),
    );
    if (typed == null || !mounted) return;
    final name = TextNormalizer.normalizeForStorage(typed);
    if (name == group.name) return;
    _report(
      await _change(l10n, storeId, (repo) => repo.rename(group.id, name)),
      l10n,
    );
  }

  Future<void> _delete(
    AppLocalizations l10n,
    String storeId,
    ProductGroup group,
    List<ProductGroup> groups,
  ) async {
    final answer = await showDialog<({String? moveTo})>(
      context: context,
      builder: (_) => _DeleteDialog(
        group: group,
        others: <ProductGroup>[
          for (final other in groups)
            if (other.id != group.id) other,
        ],
      ),
    );
    if (answer == null || !mounted) return;
    _report(
      await _change(
        l10n,
        storeId,
        (repo) => repo.delete(group.id, moveTo: answer.moveTo),
      ),
      l10n,
    );
  }

  Future<void> _moveUp(
    AppLocalizations l10n,
    String storeId,
    List<ProductGroup> groups,
    int index,
  ) async {
    final ids = <String>[for (final group in groups) group.id];
    ids.insert(index - 1, ids.removeAt(index));
    final problem =
        await _change(l10n, storeId, (repo) => repo.reorder(storeId, ids));
    if (problem != null) _report(problem, l10n);
  }

  void _report(String? problem, AppLocalizations l10n) {
    if (!mounted) return;
    if (problem == null) {
      SnackBarHelper.success(context, l10n.productTypesSaved);
    } else {
      SnackBarHelper.error(context, problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final ownerGroups = ref.watch(_ownerGroupsProvider);
    final hasGroups = ownerGroups.valueOrNull?.groups.isNotEmpty ?? false;

    return MerchantFormFrame(
      title: l10n.productTypesTitle,
      subtitle: l10n.productTypesSubtitle,
      // Pushed from the manager and the product forms, so a back arrow
      // whenever there is somewhere to go back to (at the `/AddProduct` gate
      // it leaves the add form, which is what back means there too).
      onBack: Navigator.of(context).canPop() ? () => context.pop() : null,
      footer: _buildFooter(l10n, hasGroups),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantSection(
            title: l10n.productTypesSection,
            note: l10n.productTypesSectionNote,
            showRule: false,
            children: ownerGroups.when(
              // The list stays up while a change re-reads it.
              skipLoadingOnRefresh: true,
              loading: () => const <Widget>[
                LinearProgressIndicator(minHeight: AgoraTokens.bar4),
              ],
              // A failed read is not "no groups": say so, offer it again.
              error: (Object e, StackTrace s) => <Widget>[
                MerchantNote(
                  text: l10n.errorLoadingCategories,
                  color: Theme.of(context).colorScheme.error,
                ),
                MerchantPanelAction(
                  label: l10n.retry,
                  icon: Icons.refresh_rounded,
                  onPressed: () => ref.invalidate(_ownerGroupsProvider),
                ),
              ],
              data: (data) => data == null
                  ? <Widget>[MerchantNote(text: l10n.errorLoadingCategories)]
                  : _buildGroups(l10n, data.storeId, data.groups),
            ),
          ),
          MerchantSection(
            title: l10n.productFulfilmentLabel,
            children: <Widget>[_buildModelPanel(l10n)],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroups(
    AppLocalizations l10n,
    String storeId,
    List<ProductGroup> groups,
  ) {
    return <Widget>[
      for (var i = 0; i < groups.length; i++)
        _GroupRow(
          group: groups[i],
          onRename: _busy ? null : () => _rename(l10n, storeId, groups[i]),
          onMoveUp: _busy || i == 0
              ? null
              : () => _moveUp(l10n, storeId, groups, i),
          showMoveUp: i > 0,
          // The last group stays: every product needs one.
          onDelete: _busy || groups.length < 2
              ? null
              : () => _delete(l10n, storeId, groups[i], groups),
          showDelete: groups.length > 1,
        ),
      if (groups.length >= ProductGroupRepository.maxGroups)
        MerchantNote(
          text: l10n.productGroupsLimit(
              latinInt(ProductGroupRepository.maxGroups)),
        )
      else ...<Widget>[
        MerchantTextField(
          controller: _newName,
          label: l10n.productGroupsAddLabel,
          hint: l10n.productTypesHintFirst,
          errorText: _newNameError,
          textInputAction: TextInputAction.done,
          inputFormatters: <TextInputFormatter>[
            LengthLimitingTextInputFormatter(
                ProductGroupRepository.maxNameLength),
          ],
          onChanged: (_) {
            if (_newNameError != null) setState(() => _newNameError = null);
          },
          onSubmitted: (_) => _add(l10n, storeId),
        ),
        MerchantPanelAction(
          label: l10n.productGroupsAddAction,
          icon: Icons.add_rounded,
          isPrimary: true,
          onPressed: _busy ? null : () => _add(l10n, storeId),
        ),
      ],
    ];
  }

  /// What the store's *category* decides, stated where an owner naming groups
  /// might otherwise assume these words decide it.
  ///
  /// The readout is the rule `AddProduct._handleSubmit` writes with: the
  /// owner's store's own `product_type` when it holds one of the two words,
  /// otherwise `resolveProductType` of the store's category. Until the store
  /// is known, only the note is drawn: no fulfilment is claimed that was not
  /// read.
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

  Widget _buildFooter(AppLocalizations l10n, bool hasGroups) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MerchantPrimaryButton(
          label: l10n.done,
          isBusy: _busy,
          onPressed: hasGroups ? _leave : null,
        ),
        // True only at the `/AddProduct` gate, where leaving rebuilds the
        // route into the add form.
        if (hasGroups && !_busy && _atAddProductGate()) ...<Widget>[
          const SizedBox(height: kMerchantControlGap),
          Align(
            alignment: Alignment.center,
            child: MerchantNote(text: l10n.productTypesNextStep),
          ),
        ],
      ],
    );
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

  /// At the gate: `getStore` is refreshed (it never refreshes itself), and the
  /// gate watching it rebuilds into the add form. Pushed: back. A cold link
  /// with nothing beneath: the product manager.
  void _leave() {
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
}

/// One group: its name, how many products it holds, and what can be done.
class _GroupRow extends ConsumerWidget {
  const _GroupRow({
    required this.group,
    required this.onRename,
    required this.onMoveUp,
    required this.showMoveUp,
    required this.onDelete,
    required this.showDelete,
  });

  final ProductGroup group;
  final VoidCallback? onRename;
  final VoidCallback? onMoveUp;
  final bool showMoveUp;
  final VoidCallback? onDelete;
  final bool showDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    return MerchantPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            localizedCategoryTitle(l10n, group.name),
            style: ref
                .localizedStyle(kMerchantLabelStyle)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 2),
          MerchantNote(
            text: l10n.searchGridItems(
                group.productCount, latinInt(group.productCount)),
          ),
          const SizedBox(height: kMerchantControlGap),
          // A Wrap, so Arabic labels at a raised text scale fall to a second
          // line at 320 instead of overflowing.
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              MerchantPanelAction(
                label: l10n.productGroupsRename,
                onPressed: onRename,
              ),
              if (showDelete)
                MerchantPanelAction(
                  label: l10n.delete,
                  isDanger: true,
                  onPressed: onDelete,
                ),
              if (showMoveUp)
                MerchantIconButton(
                  icon: Icons.arrow_upward_rounded,
                  tooltip: l10n.productGroupsMoveUp,
                  onPressed: onMoveUp,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pops the typed name, or null when cancelled.
class _RenameDialog extends ConsumerStatefulWidget {
  const _RenameDialog({required this.group});

  final ProductGroup group;

  @override
  ConsumerState<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends ConsumerState<_RenameDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.group.name);
  bool _tooShort = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().length < ProductGroupRepository.minNameLength) {
      setState(() => _tooShort = true);
      return;
    }
    Navigator.pop(context, _name.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    return AlertDialog(
      scrollable: true,
      content: MerchantTextField(
        controller: _name,
        label: l10n.productGroupsRename,
        helper: widget.group.productCount > 0
            ? l10n.productGroupsRenameNote
            : null,
        errorText: _tooShort ? l10n.productGroupsNameLength : null,
        autofocus: true,
        textInputAction: TextInputAction.done,
        inputFormatters: <TextInputFormatter>[
          LengthLimitingTextInputFormatter(
              ProductGroupRepository.maxNameLength),
        ],
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

/// Pops where the group's products go (null when it has none), or null when
/// cancelled. Delete stays off until a group with products has a destination.
class _DeleteDialog extends ConsumerStatefulWidget {
  const _DeleteDialog({required this.group, required this.others});

  final ProductGroup group;
  final List<ProductGroup> others;

  @override
  ConsumerState<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends ConsumerState<_DeleteDialog> {
  String? _moveTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final count = widget.group.productCount;
    final ready = count == 0 || _moveTo != null;

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.productGroupsDeleteTitle(
          localizedCategoryTitle(l10n, widget.group.name))),
      content: count == 0
          ? Text(l10n.productGroupsDeleteEmptyNote)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(l10n.productGroupsDeleteMoveNote(
                    l10n.searchGridItems(count, latinInt(count)))),
                const SizedBox(height: AgoraTokens.s16),
                MerchantDropdownField(
                  label: l10n.productGroupsMoveTo,
                  value: _moveTo,
                  options: <MerchantDropdownOption>[
                    for (final other in widget.others)
                      MerchantDropdownOption(
                        other.id,
                        localizedCategoryTitle(l10n, other.name),
                      ),
                  ],
                  onChanged: (String? id) => setState(() => _moveTo = id),
                ),
              ],
            ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: ready
              ? () => Navigator.pop<({String? moveTo})>(
                  context, (moveTo: _moveTo))
              : null,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(l10n.delete),
        ),
      ],
    );
  }
}
