import 'dart:async';

import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/category_icons.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class CategoriesScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.categories),
            bottom: TabBar(
              tabs: [
                Tab(text: l10n.expense),
                Tab(text: l10n.income),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            // Tabs stay alive in the shell, so default hero tags would clash.
            heroTag: null,
            key: const Key('addCategory'),
            tooltip: l10n.addCategory,
            onPressed: () {
              final index = DefaultTabController.of(context).index;
              unawaited(
                showCategoryEditor(
                  context,
                  kind: index == 0 ? CategoryKind.expense : CategoryKind.income,
                ),
              );
            },
            child: const Icon(Icons.add),
          ),
          body: AsyncValueView(
            value: ref.watch(categoriesProvider),
            data: (all) => TabBarView(
              children: [
                _CategoryList(categories: all, kind: CategoryKind.expense),
                _CategoryList(categories: all, kind: CategoryKind.income),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryList extends ConsumerWidget {
  const new({required this.categories, required this.kind});

  final List<CategoryRow> categories;
  final CategoryKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ofKind = [
      for (final c in categories)
        if (c.kind == kind) c,
    ];
    final parents = [
      for (final c in ofKind)
        if (c.parentId == null) c,
    ];
    final tiles = <Widget>[];
    for (final parent in parents) {
      tiles.add(_tile(context, ref, parent, l10n));
      for (final child in ofKind.where((c) => c.parentId == parent.id)) {
        tiles.add(_tile(context, ref, child, l10n, indent: true));
      }
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: tiles,
    );
  }

  Widget _tile(
    BuildContext context,
    WidgetRef ref,
    CategoryRow c,
    AppLocalizations l10n, {
    bool indent = false,
  }) {
    final color = c.color == null ? null : Color(c.color!);
    return ListTile(
      contentPadding: EdgeInsets.only(left: indent ? 56 : 16, right: 8),
      leading: Icon(iconByName(c.icon), color: color),
      title: Text(
        categoryDisplayName(c, Localizations.localeOf(context).languageCode),
      ),
      onTap: () => showCategoryEditor(context, kind: c.kind, existing: c),
      trailing: PopupMenuButton<String>(
        onSelected: (value) async {
          final repo = ref.read(categoriesRepositoryProvider);
          if (value == 'sub') {
            await showCategoryEditor(context, kind: c.kind, parent: c);
          } else if (value == 'archive') {
            final ok = await confirmAction(
              context,
              title: l10n.archiveCategory,
              message: l10n.archiveCategoryMessage,
              confirmLabel: l10n.archive,
            );
            if (ok) await repo.archive(c.id);
          }
        },
        itemBuilder: (context) => [
          if (c.parentId == null)
            PopupMenuItem(value: 'sub', child: Text(l10n.addSubcategory)),
          PopupMenuItem(value: 'archive', child: Text(l10n.archive)),
        ],
      ),
    );
  }
}

/// Dialog to create or edit a category.
Future<void> showCategoryEditor(
  BuildContext context, {
  required CategoryKind kind,
  CategoryRow? existing,
  CategoryRow? parent,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        _CategoryEditor(kind: kind, existing: existing, parent: parent),
  );
}

class _CategoryEditor extends ConsumerStatefulWidget {
  const new({required this.kind, this.existing, this.parent});

  final CategoryKind kind;
  final CategoryRow? existing;
  final CategoryRow? parent;

  @override
  ConsumerState<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends ConsumerState<_CategoryEditor> {
  final _name = TextEditingController();
  late String _icon =
      widget.existing?.icon ?? widget.parent?.icon ?? 'shopping_cart';
  late int _color =
      widget.existing?.color ?? widget.parent?.color ?? categoryColors.first;

  /// Name as the person sees it (a system category may be translated).
  String? _shownName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final existing = widget.existing;
    if (existing != null && _shownName == null) {
      _shownName = categoryDisplayName(
        existing,
        Localizations.localeOf(context).languageCode,
      );
      _name.text = _shownName!;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    var name = _name.text.trim();
    if (name.isEmpty) return;
    final repo = ref.read(categoriesRepositoryProvider);
    final existing = widget.existing;
    if (existing != null) {
      // An untouched translated name keeps the stored one, so the category
      // stays translated instead of being pinned to one language.
      if (name == _shownName) name = existing.name;
      await repo.edit(existing.id, name: name, icon: _icon, color: _color);
    } else {
      await repo.create(
        name: name,
        kind: widget.kind,
        parentId: widget.parent?.id,
        icon: _icon,
        color: _color,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.existing != null
            ? l10n.editCategory
            : (widget.parent != null ? l10n.addSubcategory : l10n.addCategory),
      ),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('categoryName'),
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.accountName),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final entry in categoryIcons.entries)
                    IconButton(
                      isSelected: entry.key == _icon,
                      style: IconButton.styleFrom(
                        backgroundColor: entry.key == _icon
                            ? Color(_color).withValues(alpha: 0.2)
                            : null,
                      ),
                      icon: Icon(entry.value, color: Color(_color)),
                      onPressed: () => setState(() => _icon = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                children: [
                  for (final (i, c) in categoryColors.indexed)
                    Semantics(
                      button: true,
                      selected: c == _color,
                      label: l10n.colorOption(i + 1),
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => setState(() => _color = c),
                        radius: 24,
                        // 48 dp touch target around a 28 dp swatch.
                        child: SizedBox.square(
                          dimension: 48,
                          child: Center(
                            child: CircleAvatar(
                              radius: 14,
                              backgroundColor: Color(c),
                              child: c == _color
                                  ? const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('saveCategory'),
          onPressed: _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
