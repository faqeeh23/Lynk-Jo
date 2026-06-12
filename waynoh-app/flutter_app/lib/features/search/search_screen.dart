import 'package:flutter/widgets.dart';
import 'smart_search_screen.dart';

/// Legacy entrypoint kept for backward compatibility.
/// The implementation is intentionally unified with API-powered SmartSearch.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SmartSearchScreen();
  }
}
