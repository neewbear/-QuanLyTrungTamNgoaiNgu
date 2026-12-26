import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';

/// Tin tức, sự kiện & thông tin tuyển sinh của trung tâm.
class NewsScreen extends StatefulWidget {
  final Future<void> Function(int) onOpenNews;

  const NewsScreen({super.key, required this.onOpenNews});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<NewsItem> _all = [];
  bool _loading = true;
  String? _error;
  String? _category;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _all.isEmpty;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/tin-tuc');
      if (!mounted) return;
      setState(() {
        _all = (raw as List<dynamic>)
            .map((e) => NewsItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.unauthorized
            ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
            : e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được tin tức. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  List<String> get _categories {
    final result = <String>[];
    for (final item in _all) {
      final name = item.danhMuc.trim();
      if (name.isNotEmpty && !result.contains(name)) result.add(name);
    }
    return result;
  }

  List<NewsItem> get _filtered {
    final q = _query.trim().toLowerCase();
    return _all.where((item) {
      if (_category != null && item.danhMuc != _category) return false;
      if (q.isNotEmpty) {
        final haystack = '${item.tieuDe} ${item.tomTat ?? ''}'.toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

    final filtered = _filtered;
    final categories = _categories;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          InfoCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconBadge(
                      icon: Icons.newspaper_outlined,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tin tức & sự kiện',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Thông tin tuyển sinh, lịch thi và hoạt động trung tâm.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _load,
                      tooltip: 'Làm mới',
                      icon: const Icon(Icons.refresh, color: AppTheme.primary),
                    ),
                  ],
                ),
                const Divider(height: 22),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Tìm tin tức...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Xóa tìm kiếm',
                            icon: const Icon(Icons.close, size: 19),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    children: [
                      ChoicePill(
                        label: 'Tất cả',
                        selected: _category == null,
                        count: _all.length,
                        onTap: () => setState(() => _category = null),
                      ),
                      for (final name in categories)
                        ChoicePill(
                          label: name,
                          selected: _category == name,
                          count: _all.where((e) => e.danhMuc == name).length,
                          onTap: () => setState(() => _category = name),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SectionTitle('Danh sách tin (${filtered.length})'),
          if (filtered.isEmpty)
            InfoCard(
              child: EmptyState(
                message: _all.isEmpty
                    ? 'Chưa có tin tức nào được đăng.'
                    : 'Không tìm thấy tin tức phù hợp.',
                icon: Icons.newspaper_outlined,
              ),
            )
          else
            AutoGrid(
              minItemWidth: 300,
              maxColumns: 3,
              children: [
                for (final item in filtered)
                  NewsCard(
                    item: item,
                    onTap: () async {
                  await widget.onOpenNews(item.id);
                  if (mounted) await _load();
                },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
