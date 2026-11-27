
import 'package:flutter/material.dart';

import '../../../../core/app_scope.dart';
import '../../models/shopping_item.dart';
import '../widgets/shopping_cart_bar.dart';
import '../widgets/shopping_item_card.dart';
import '../widgets/shopping_search_bar.dart';
import '../widgets/shopping_section_header.dart';
import '../widgets/nearby_stores_map.dart';

import 'google_maps_test_screen.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String? _householdId;
  Stream<List<ShoppingItem>>? _itemsStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final session = AppScope.session(context);
    final householdId = session.profile?.householdId;

    if (_householdId != householdId) {
      _householdId = householdId;

      _itemsStream = householdId == null
          ? null
          : AppScope.services(context)
              .shopping
              .watchShoppingItems(householdId);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showItemDialog({
    ShoppingItem? item,
  }) async {
    final result = await showDialog<_ShoppingItemInput>(
      context: context,
      builder: (dialogContext) {
        return _ShoppingItemDialog(item: item);
      },
    );

    if (result == null || !mounted) return;

    await _saveItem(result, existingItem: item);
  }

  Future<void> _saveItem(
    _ShoppingItemInput input, {
    ShoppingItem? existingItem,
  }) async {
    final householdId = _householdId;
    final userId = AppScope.session(context).userId;

    if (householdId == null || userId == null) return;

    final repository = AppScope.services(context).shopping;

    try {
      if (existingItem == null) {
        await repository.addShoppingItem(
          householdId: householdId,
          name: input.name,
          subtitle: input.subtitle,
          price: input.price,
          iconCodePoint:
              Icons.shopping_basket_outlined.codePoint,
          addedBy: userId,
        );
      } else {
        await repository.updateShoppingItem(
          householdId: householdId,
          itemId: existingItem.id,
          name: input.name,
          subtitle: input.subtitle,
          price: input.price,
          iconCodePoint: existingItem.iconCodePoint,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingItem == null
                ? 'Shopping item added!'
                : 'Shopping item updated!',
          ),
        ),
      );
    } catch (error, stackTrace) {
      print('SHOPPING ERROR: $error');
      print(stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save shopping item: $error'),
        ),
      );
    }
  }

  Future<void> _updateQuantity(
    ShoppingItem item,
    int change,
  ) async {
    final householdId = _householdId;
    if (householdId == null) return;

    try {
      await AppScope.services(context).shopping.updateCartCount(
            householdId: householdId,
            itemId: item.id,
            cartCount: item.cartCount + change,
          );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update quantity: $error'),
        ),
      );
    }
  }

  Future<void> _deleteItem(ShoppingItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Item?'),
          content: Text(
            'Are you sure you want to delete "${item.name}" '
            'from the household shopping list?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final householdId = _householdId;
    if (householdId == null) return;

    try {
      await AppScope.services(context).shopping.deleteShoppingItem(
            householdId: householdId,
            itemId: item.id,
          );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete item: $error'),
        ),
      );
    }
  }

  void _showCart(List<ShoppingItem> items) {
    final cartItems = items
        .where((item) => item.cartCount > 0)
        .toList();

    final total = cartItems.fold<double>(
      0,
      (sum, item) => sum + item.price * item.cartCount,
    );

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Shopping Cart'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...cartItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.name} × ${item.cartCount}',
                          ),
                        ),
                        Text(
                          '\$${(item.price * item.cartCount).toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '\$${total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_householdId == null || _itemsStream == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: const Center(
          child: Text(
            'Set up or join a household to use shopping.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: StreamBuilder<List<ShoppingItem>>(
        stream: _itemsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load shopping items.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
                  ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final items = snapshot.data ?? [];

          final searchText =
              _searchController.text.toLowerCase();

          final filteredItems = items.where((item) {
            return item.name.toLowerCase().contains(searchText) ||
                item.subtitle.toLowerCase().contains(searchText);
          }).toList();

          final totalItemsInCart = items.fold<int>(
            0,
            (sum, item) => sum + item.cartCount,
          );

          final totalPrice = items.fold<double>(
            0,
            (sum, item) => sum + item.price * item.cartCount,
          );

          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      24,
                      8,
                      24,
                      100,
                    ),
                    children: [
                      const SizedBox(height: 20),

                      ShoppingSearchBar(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                      ),

                      const SizedBox(height: 24),

                      ShoppingSectionHeader(
                        itemCount: items.length,
                      ),

                      const SizedBox(height: 16),

                      // Nearby grocery stores map preview.
                      Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                theme.colorScheme.outlineVariant,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Nearby Grocery Stores',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight:
                                            FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.near_me_outlined,
                                    color:
                                        theme.colorScheme.primary,
                                  ),
                                ],
                              ),
                            ),

                            const NearbyStoresMap(
                              height: 180,
                            ),

                            Padding(
                              padding:
                                  const EdgeInsets.all(12),
                              child: SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const GoogleMapsTestScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.map_outlined,
                                  ),
                                  label: const Text(
                                    'Explore Nearby Stores',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 48,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.shopping_basket_outlined,
                                size: 56,
                                color: theme.colorScheme
                                    .onSurfaceVariant,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Your shopping list is empty',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Add your first household shopping item.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (filteredItems.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              'No matching shopping items found.',
                            ),
                          ),
                        )
                      else
                        ...filteredItems.map(
                          (item) => ShoppingItemCard(
                            item: item,
                            onAdd: () =>
                                _updateQuantity(item, 1),
                            onRemove: () =>
                                _updateQuantity(item, -1),
                            onEdit: () =>
                                _showItemDialog(item: item),
                            onDelete: () => _deleteItem(item),
                          ),
                        ),
                    ],
                  ),
                ),

                if (totalItemsInCart > 0)
                  ShoppingCartBar(
                    totalItems: totalItemsInCart,
                    totalPrice: totalPrice,
                    onPressed: () => _showCart(items),
                  ),
              ],
            ),
          );
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showItemDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),

      floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,
    );
  }
}

class _ShoppingItemInput {
  final String name;
  final String subtitle;
  final double price;

  const _ShoppingItemInput({
    required this.name,
    required this.subtitle,
    required this.price,
  });
}

class _ShoppingItemDialog extends StatefulWidget {
  final ShoppingItem? item;

  const _ShoppingItemDialog({
    this.item,
  });

  @override
  State<_ShoppingItemDialog> createState() =>
      _ShoppingItemDialogState();
}

class _ShoppingItemDialogState
    extends State<_ShoppingItemDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _priceController;

  @override
  void initState() {
    super.initState();

    final item = widget.item;

    _nameController = TextEditingController(
      text: item?.name ?? '',
    );

    _subtitleController = TextEditingController(
      text: item?.subtitle ?? '',
    );

    _priceController = TextEditingController(
      text: item == null
          ? ''
          : item.price.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subtitleController.dispose();
    _priceController.dispose();

    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      _ShoppingItemInput(
        name: _nameController.text.trim(),
        subtitle: _subtitleController.text.trim(),
        price: double.parse(
          _priceController.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.item != null;

    return AlertDialog(
      title: Text(
        isEditing ? 'Edit Shopping Item' : 'Add Shopping Item',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Item name',
                  hintText: 'e.g. Whole milk',
                ),
                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return 'Please enter an item name';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _subtitleController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g. 1 litre',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Price',
                  prefixText: '\$',
                ),
                validator: (value) {
                  final price = double.tryParse(
                    value?.trim() ?? '',
                  );

                  if (price == null || price < 0) {
                    return 'Enter a valid price';
                  }

                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(
            isEditing ? 'Save Changes' : 'Add Item',
          ),
        ),
      ],
    );
  }
}
