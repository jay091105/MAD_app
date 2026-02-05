import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../services/scan_service.dart';
import '../../model/scan_model.dart';
import '../../model/ocr_result_model.dart';
import '../../config/routes.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scanService = context.read<ScanService>();
      if (scanService.scans.isEmpty) {
        scanService.fetchScans();
      }
    });
  }

  List<ScanModel> _getFilteredScans(List<ScanModel> allScans) {
    if (_searchQuery.isEmpty) return [];
    
    return allScans.where((scan) {
      final query = _searchQuery.toLowerCase();
      final titleMatch = scan.title.toLowerCase().contains(query);
      final textMatch = scan.text.toLowerCase().contains(query);
      return titleMatch || textMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final scanService = context.watch<ScanService>();
    final filteredScans = _getFilteredScans(scanService.scans);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 24),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            onChanged: (value) => setState(() => _searchQuery = value),
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: "Search titles or content...",
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              filled: true,
              fillColor: isDark ? AppTheme.darkSurface : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.primaryEmerald, width: 1.5),
              ),
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _searchQuery.isEmpty
          ? _buildInitialState()
          : filteredScans.isEmpty
              ? _buildNoResultsState()
              : _buildResultsList(filteredScans),
    );
  }

  Widget _buildInitialState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.manage_search_rounded, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 24),
          Text(
            "Start typing to search...",
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 24),
          Text(
            "No results for \"$_searchQuery\"",
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsList(List<ScanModel> scans) {
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: scans.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final scan = scans[index];
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).colorScheme.outline.withOpacity(0.2)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.description_rounded, color: AppTheme.primaryEmerald, size: 20),
            ),
            title: Text(
              scan.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(scan.createdAt),
                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                if (_searchQuery.isNotEmpty && scan.text.toLowerCase().contains(_searchQuery.toLowerCase()))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _getSnippet(scan.text, _searchQuery),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                    ),
                  ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right_rounded, size: 20),
            onTap: () {
              final ocrResult = OcrResult.fromRawText(scan.text);
              Navigator.pushNamed(context, Routes.card, arguments: {
                'company': ocrResult.company,
                'names': [ocrResult.name ?? "Unknown"],
                'phones': ocrResult.phones,
                'email': ocrResult.email ?? "N/A",
                'rawText': ocrResult.rawText,
              });
            },
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }

  String _getSnippet(String text, String query) {
    final index = text.toLowerCase().indexOf(query.toLowerCase());
    if (index == -1) return "";
    
    int start = index - 20;
    if (start < 0) start = 0;
    
    int end = index + query.length + 30;
    if (end > text.length) end = text.length;
    
    String snippet = text.substring(start, end).replaceAll("\n", " ");
    if (start > 0) snippet = "...$snippet";
    if (end < text.length) snippet = "$snippet...";
    
    return snippet;
  }
}
