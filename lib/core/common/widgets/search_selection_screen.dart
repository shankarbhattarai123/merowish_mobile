import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';

class SearchSelectionScreen<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final String Function(T) itemAsString;
  final T? selectedItem;

  const SearchSelectionScreen({
    super.key,
    required this.title,
    required this.items,
    required this.itemAsString,
    this.selectedItem,
  });

  @override
  State<SearchSelectionScreen<T>> createState() =>
      _SearchSelectionScreenState<T>();
}

class _SearchSelectionScreenState<T> extends State<SearchSelectionScreen<T>> {
  late List<T> _filteredItems;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredItems = List<T>.from(widget.items);
    _searchController.addListener(_onSearch);
  }

  @override
  void didUpdateWidget(SearchSelectionScreen<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Refresh the list when the parent's items change (e.g., async load completes)
    if (widget.items.length != oldWidget.items.length) {
      _applyFilter(_searchController.text);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch() {
    _applyFilter(_searchController.text);
  }

  void _applyFilter(String text) {
    final query = text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List<T>.from(widget.items);
      } else {
        _filteredItems = widget.items.where((item) {
          return widget.itemAsString(item).toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.title, style: header4),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              autofocus: false,
              style: header4.copyWith(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle: header5.copyWith(color: ThemeColor.slate400),
                prefixIcon: const Icon(
                  Icons.search,
                  color: ThemeColor.slate400,
                ),
                filled: true,
                fillColor: isDark
                    ? theme.colorScheme.surface
                    : ThemeColor.slate50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: ThemeColor.indigo600,
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
          ),
          if (_filteredItems.isEmpty)
            Expanded(
              child: Center(
                child: Text(
                  widget.items.isEmpty
                      ? 'No options available'
                      : 'No results found',
                  style: header6.copyWith(color: ThemeColor.slate400),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: _filteredItems.length,
                itemBuilder: (context, index) {
                  final item = _filteredItems[index];
                  final isSelected = item == widget.selectedItem;

                  return InkWell(
                    onTap: () {
                      Get.back(result: item);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: theme.dividerColor.withOpacity(0.5),
                          ),
                        ),
                        color: isSelected
                            ? ThemeColor.indigo600.withOpacity(0.05)
                            : Colors.transparent,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              widget.itemAsString(item),
                              style: header5.copyWith(
                                color: isSelected
                                    ? ThemeColor.indigo600
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check,
                              color: ThemeColor.indigo600,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
