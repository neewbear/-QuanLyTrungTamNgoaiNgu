import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';

/// Chi tiết một tin tức của trung tâm.
class NewsDetailScreen extends StatefulWidget {
  final int newsId;

  const NewsDetailScreen({super.key, required this.newsId});

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  NewsItem? _item;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _item == null;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/tin-tuc/${widget.newsId}');
      if (!mounted) return;
      setState(() {
        _item = NewsItem.fromJson(raw as Map<String, dynamic>);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được tin tức.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tin tức'),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView();
    if (_error != null && _item == null) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    final item = _item;
    if (item == null) {
      return ErrorState(
        message: _error ?? 'Không tìm thấy tin tức.',
        onRetry: _load,
      );
    }
    final content = (item.noiDung ?? '').trim();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusChip(label: item.danhMuc, color: AppTheme.primary),
                      if (item.ghim)
                        const StatusChip(
                          label: 'Tin ghim',
                          color: AppTheme.accent,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.tieuDe,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.event_outlined,
                        size: 16,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${formatDate(item.ngayDang)} • Trung tâm ngoại ngữ Sào La',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (item.tomTat != null &&
                      item.tomTat!.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.soft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Text(
                        item.tomTat!.trim(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  InfoCard(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      content.isEmpty ? 'Nội dung tin đang được cập nhật.' : content,
                      style: const TextStyle(
                        fontSize: 14.5,
                        height: 1.65,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
