// lib/core/performance/widget_optimization_guide.dart

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// WIDGET REBUILD OPTIMIZATION GUIDE
/// ═══════════════════════════════════════════════════════════════════════
///
/// This file documents best practices for reducing unnecessary widget rebuilds
/// in the Flutter app to improve performance.

// ═══════════════════════════════════════════════════════════════════════
// 1. USE CONST CONSTRUCTORS EVERYWHERE POSSIBLE
// ═══════════════════════════════════════════════════════════════════════

/// ✅ GOOD: Const constructors for static widgets
class GoodStaticWidget extends StatelessWidget {
  const GoodStaticWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Text('Static content'),
        SizedBox(height: 16),
        Icon(Icons.check),
      ],
    );
  }
}

/// ❌ BAD: Non-const for static content
class BadStaticWidget extends StatelessWidget {
  const BadStaticWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      // Missing const!
      children: [
        Text('Static content'), // Missing const!
        SizedBox(height: 16), // Missing const!
        Icon(Icons.check), // Missing const!
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 2. USE RepaintBoundary FOR EXPENSIVE WIDGETS
// ═══════════════════════════════════════════════════════════════════════

/// ✅ GOOD: RepaintBoundary around list items
class OptimizedProductList extends StatelessWidget {
  final List<Product> products;

  const OptimizedProductList({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        return RepaintBoundary(
          // Prevents rebuilding other items when one changes
          child: ProductCard(product: products[index]),
        );
      },
    );
  }
}

/// ✅ GOOD: RepaintBoundary for complex animations
class AnimatedWidget extends StatefulWidget {
  const AnimatedWidget({super.key});

  @override
  State<AnimatedWidget> createState() => _AnimatedWidgetState();
}

class _AnimatedWidgetState extends State<AnimatedWidget> {
  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      // Isolates animation repaints
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        // ... animation properties
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 3. USE ValueListenableBuilder FOR SMALL STATE CHANGES
// ═══════════════════════════════════════════════════════════════════════

/// ✅ GOOD: Only rebuild what's necessary
class CounterWidget extends StatefulWidget {
  const CounterWidget({super.key});

  @override
  State<CounterWidget> createState() => _CounterWidgetState();
}

class _CounterWidgetState extends State<CounterWidget> {
  final ValueNotifier<int> _counter = ValueNotifier<int>(0);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('Static header'), // Never rebuilds

        ValueListenableBuilder<int>(
          valueListenable: _counter,
          builder: (context, value, child) {
            // Only this rebuilds on counter change
            return Text('Count: $value');
          },
        ),

        ElevatedButton(
          onPressed: () => _counter.value++,
          child: const Text('Increment'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _counter.dispose();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 4. OPTIMIZE RIVERPOD SELECTORS
// ═══════════════════════════════════════════════════════════════════════

/// ❌ BAD: Rebuilds on every state change
class BadConsumerWidget extends ConsumerWidget {
  const BadConsumerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider); // Watches entire state

    return Text('Items: ${cart.items.length}');
  }
}

/// ✅ GOOD: Only rebuilds when count changes
class GoodConsumerWidget extends ConsumerWidget {
  const GoodConsumerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only rebuilds when itemCount changes
    final itemCount = ref.watch(
      cartProvider.select((cart) => cart.items.length),
    );

    return Text('Items: $itemCount');
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 5. EXTRACT CHILD WIDGETS
// ═══════════════════════════════════════════════════════════════════════

/// ❌ BAD: Entire widget rebuilds
class BadParentWidget extends StatefulWidget {
  const BadParentWidget({super.key});

  @override
  State<BadParentWidget> createState() => _BadParentWidgetState();
}

class _BadParentWidgetState extends State<BadParentWidget> {
  final int _counter = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Count: $_counter'), // Dynamic
        // This complex widget rebuilds unnecessarily! ❌
        const ComplexStaticContent(),
      ],
    );
  }
}

/// ✅ GOOD: Extract static parts
class GoodParentWidget extends StatefulWidget {
  const GoodParentWidget({super.key});

  @override
  State<GoodParentWidget> createState() => _GoodParentWidgetState();
}

class _GoodParentWidgetState extends State<GoodParentWidget> {
  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Text('Count: 0'), // Static for example
        ComplexStaticContent(), // Const = never rebuilds! ✅
      ],
    );
  }
}

class ComplexStaticContent extends StatelessWidget {
  const ComplexStaticContent({super.key});

  @override
  Widget build(BuildContext context) {
    // Expensive layout that doesn't change
    return const Column(
      children: [
        // ... complex static content
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 6. USE KEYS WISELY
// ═══════════════════════════════════════════════════════════════════════

/// ✅ GOOD: Keys for list items
class ProductListWithKeys extends StatelessWidget {
  final List<Product> products;

  const ProductListWithKeys({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];

        return ProductCard(
          key: ValueKey(product.id), // Preserve state on reorder
          product: product,
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// SUMMARY CHECKLIST
// ═══════════════════════════════════════════════════════════════════════

/// Performance Optimization Checklist:
///
/// ✅ Use const constructors for all static widgets
/// ✅ Add RepaintBoundary around:
///    - List items
///    - Complex animations
///    - Heavy layouts
/// ✅ Use ValueListenableBuilder for small state changes
/// ✅ Use Riverpod .select() to watch specific fields
/// ✅ Extract static child widgets into const widgets
/// ✅ Use ValueKey for list items with stable IDs
/// ✅ Avoid rebuilding entire trees (use Consumer in subtrees)
/// ✅ Profile with Flutter DevTools to find bottlenecks

// Placeholder classes for examples
class Product {
  final String id;
  final String name;
  Product({required this.id, required this.name});
}

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() => CartState();
  
  void addItem(Product product) {
    state = CartState(items: [...state.items, product]);
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(() {
  return CartNotifier();
});

class CartState {
  final List<Product> items;
  CartState({this.items = const []});
}
