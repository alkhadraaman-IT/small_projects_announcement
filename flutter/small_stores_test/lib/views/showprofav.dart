import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'appbar.dart';
import 'drawer.dart';
import '../models/usermodel.dart';
import 'product.dart';
import '../providers/product_favorite_provider.dart';
import '../providers/product_provider.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';

class ShowProFav extends ConsumerStatefulWidget {
  final int product_id;
  final User user;

  ShowProFav({required this.product_id, required this.user});

  @override
  ConsumerState<ShowProFav> createState() => _ShowProFav();
}

class _ShowProFav extends ConsumerState<ShowProFav> {
  late final Object _instanceKey;

  ProductInstance get _productInstance => (
    userId: widget.user.id,
    productId: widget.product_id,
    instanceKey: _instanceKey,
  );

  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
  }

  Future<void> _handleFavorite(ProductInstance instance) async {
    final provider = productFavoriteProvider(instance);
    final notifier = ref.read(provider.notifier);
    final result = await notifier.toggleFavorite();
    if (!mounted) return;

    switch (result) {
      case FavoriteToggleResult.added:
      case FavoriteToggleResult.removed:
        return;
      case FavoriteToggleResult.duplicate:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(a_product_added_already)));
        await notifier.reload();
        if (!mounted) return;
        await notifier.refreshCount();
      case FavoriteToggleResult.failure:
        final error = ref.read(provider).value?.error;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$a_error_occurred: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final instance = _productInstance;
    final favorite = ref.watch(productFavoriteProvider(instance));
    final data = favorite.value;
    final isLoading = data == null && favorite.isLoading;
    final isFavorite = data?.existingFavorite?.state == 1;
    final loadError = data?.loadError;
    return Scaffold(
      appBar: CustomAppBar(),
      drawer: CustomDrawer(user: widget.user),
      body: Stack(
        children: [
          if (data?.product != null)
            // TODO Phase 3: displayed likes count comes from ProductBody's own
            // fetch; wrapper refresh does not update it. Fix by wiring toggle
            // to body refresh.
            ProductBody(
              product_id: widget.product_id,
              user: widget.user,
              canEditAvailability: false,
              productInstance: instance,
            ),
          if (isLoading) Center(child: CircularProgressIndicator()),
          if (data?.product == null && loadError != null)
            Center(child: Text(loadError)),
        ],
      ),
      floatingActionButton:
          isLoading
              ? SizedBox()
              : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FloatingActionButton(
                    onPressed: () => _handleFavorite(instance),
                    backgroundColor: isFavorite ? Colors.white : color_main,
                    child: Icon(
                      Icons.favorite,
                      color: isFavorite ? color_main : Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
    );
  }
}
