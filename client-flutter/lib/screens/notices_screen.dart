import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'class_detail_screen.dart';

/// Thông báo từ các lớp học của học viên.
/// - Chưa đọc luôn được sắp lên đầu, sau đó thông báo mới nhất lên trước.
/// - Lọc theo trạng thái: Tất cả / Chưa đọc / Đã đọc.
/// - Đánh dấu đã đọc / chưa đọc từng thông báo hoặc đọc tất cả.
class NoticesScreen extends StatefulWidget {
  /// Mở chi tiết lớp do HomeShell điều phối; nếu null sẽ tự điều hướng.
  final ValueChanged<int>? onOpenClass;

  const NoticesScreen({super.key, this.onOpenClass});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  List<NoticeItem> _items = [];
  bool _loading = true;
  bool _markingAll = false;
  String? _error;
  String _filter = 'tat_ca';
  final Set<int> _toggling = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  int get _unreadCount => _items.where((e) => !e.daDoc).length;
  int get _readCount => _items.length - _unreadCount;

  List<NoticeItem> get _visibleItems {
    switch (_filter) {
      case 'chua_doc':
        return _items.where((e) => !e.daDoc).toList();
      case 'da_doc':
        return _items.where((e) => e.daDoc).toList();
      default:
        return _items;
    }
  }

  /// Chưa đọc trước, sau đó mới nhất lên đầu (cùng thời điểm thì mã lớn trước).
  void _sortItems() {
    _items.sort((a, b) {
      if (a.daDoc != b.daDoc) return a.daDoc ? 1 : -1;
      final byTime = (b.dangLuc ?? '').compareTo(a.dangLuc ?? '');
      if (byTime != 0) return byTime;
      return b.id.compareTo(a.id);
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/thong-bao');
      if (!mounted) return;
      setState(() {
        _items = (raw as List<dynamic>)
            .map((e) => NoticeItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _sortItems();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final message = e.unauthorized
          ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
          : e.message;
      _handleLoadError(message);
    } catch (_) {
      if (!mounted) return;
      _handleLoadError('Không tải được thông báo. Vui lòng thử lại.');
    }
  }

  void _handleLoadError(String message) {
    if (_items.isEmpty) {
      setState(() {
        _error = message;
        _loading = false;
      });
      return;
    }
    setState(() => _loading = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _setRead(
    NoticeItem item,
    bool read, {
    bool showMessage = true,
  }) async {
    if (_toggling.contains(item.id)) return;
    setState(() => _toggling.add(item.id));
    try {
      if (read) {
        await ApiClient.post('/client/thong-bao/${item.id}/doc', const {});
      } else {
        await ApiClient.delete('/client/thong-bao/${item.id}/doc');
      }
      if (!mounted) return;
      setState(() {
        _toggling.remove(item.id);
        _items = [
          for (final e in _items)
            if (e.id == item.id) e.copyWith(daDoc: read) else e,
        ];
        _sortItems();
      });
      if (showMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              read
                  ? 'Đã đánh dấu thông báo là đã đọc'
                  : 'Đã chuyển thông báo thành chưa đọc',
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _toggling.remove(item.id));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _toggling.remove(item.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không cập nhật được trạng thái thông báo.'),
        ),
      );
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll || _unreadCount == 0) return;
    setState(() => _markingAll = true);
    try {
      await ApiClient.post('/client/thong-bao/doc-tat-ca', const {});
      if (!mounted) return;
      setState(() {
        _markingAll = false;
        _items = [for (final e in _items) e.copyWith(daDoc: true)];
        _sortItems();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã đánh dấu tất cả thông báo là đã đọc')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _markingAll = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _markingAll = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể đánh dấu tất cả là đã đọc.')),
      );
    }
  }

  Future<void> _openClass(int lopId) async {
    if (lopId <= 0) return;
    if (widget.onOpenClass != null) {
      widget.onOpenClass!(lopId);
      return;
    }
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClassDetailScreen(lopId: lopId)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _onTapCard(NoticeItem item) async {
    if (!item.daDoc) {
      await _setRead(item, true, showMessage: false);
      if (!mounted) return;
    }
    if (item.lopId > 0) await _openClass(item.lopId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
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
    if (_error != null && _items.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    final visible = _visibleItems;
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
                      icon: Icons.campaign_outlined,
                      color: Color(0xFF0891B2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Thông báo từ lớp học',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _items.isEmpty
                                ? 'Chưa có thông báo nào từ lớp học.'
                                : '$_unreadCount chưa đọc • ${_items.length} thông báo. '
                                      'Thông báo chưa đọc và mới nhất luôn ở trên đầu.',
                            style: const TextStyle(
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
                      icon: const Icon(
                        Icons.refresh,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                if (_items.isNotEmpty) ...[
                  const Divider(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _unreadCount == 0 || _markingAll
                          ? null
                          : _markAllRead,
                      icon: _markingAll
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.done_all, size: 18),
                      label: Text(
                        _unreadCount == 0
                            ? 'Tất cả đã đọc'
                            : 'Đọc tất cả ($_unreadCount)',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_items.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              children: [
                ChoicePill(
                  label: 'Tất cả',
                  icon: Icons.all_inbox_outlined,
                  selected: _filter == 'tat_ca',
                  count: _items.length,
                  onTap: () => setState(() => _filter = 'tat_ca'),
                ),
                ChoicePill(
                  label: 'Chưa đọc',
                  icon: Icons.mark_email_unread_outlined,
                  selected: _filter == 'chua_doc',
                  count: _unreadCount,
                  color: const Color(0xFF0891B2),
                  onTap: () => setState(() => _filter = 'chua_doc'),
                ),
                ChoicePill(
                  label: 'Đã đọc',
                  icon: Icons.mark_email_read_outlined,
                  selected: _filter == 'da_doc',
                  count: _readCount,
                  color: AppTheme.success,
                  onTap: () => setState(() => _filter = 'da_doc'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SectionTitle(
              _filter == 'chua_doc'
                  ? 'Thông báo chưa đọc'
                  : _filter == 'da_doc'
                      ? 'Thông báo đã đọc'
                      : 'Danh sách thông báo',
            ),
            if (visible.isEmpty)
              InfoCard(
                child: EmptyState(
                  message: _filter == 'chua_doc'
                      ? 'Bạn đã đọc hết thông báo.'
                      : 'Chưa có thông báo nào trong mục này.',
                  icon: _filter == 'chua_doc'
                      ? Icons.mark_email_read_outlined
                      : Icons.notifications_none,
                ),
              )
            else
              for (final item in visible) _buildCard(item),
          ] else
            const InfoCard(
              child: EmptyState(
                message: 'Chưa có thông báo nào từ lớp học.',
                icon: Icons.notifications_none,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard(NoticeItem item) {
    final unread = !item.daDoc;
    final busy = _toggling.contains(item.id);
    final canOpen = item.lopId > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17.5),
        border: Border.all(
          color: unread
              ? AppTheme.accent.withValues(alpha: 0.85)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: InfoCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(14),
        onTap: () => _onTapCard(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBadge(
                  icon: unread
                      ? Icons.mark_email_unread_outlined
                      : Icons.mark_email_read_outlined,
                  color: unread
                      ? const Color(0xFF0891B2)
                      : AppTheme.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.tieuDe,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: unread
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: const Color(0xFF111827),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusChip(
                            label: unread ? 'Mới' : 'Đã đọc',
                            color: unread
                                ? const Color(0xFF0891B2)
                                : AppTheme.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.maLop}'
                        '${item.tenKhoaHoc.isEmpty ? '' : ' • ${item.tenKhoaHoc}'}'
                        ' • ${formatDateTime(item.dangLuc)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (item.trangThaiLop.isNotEmpty) ...[
              const SizedBox(height: 8),
              StatusChip(
                label: classStatusLabel(item.trangThaiLop),
                color: classStatusColor(item.trangThaiLop),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              item.noiDung,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: unread
                    ? const Color(0xFF1F2937)
                    : const Color(0xFF4B5563),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 2,
              children: [
                if (canOpen)
                  TextButton.icon(
                    onPressed: () => _openClass(item.lopId),
                    icon: const Icon(Icons.chevron_right, size: 16),
                    iconAlignment: IconAlignment.end,
                    label: const Text('Xem lớp học'),
                    style: TextButton.styleFrom(
                      textStyle: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                TextButton.icon(
                  onPressed: busy ? null : () => _setRead(item, !item.daDoc),
                  icon: busy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          unread ? Icons.done : Icons.mark_email_unread_outlined,
                          size: 16,
                        ),
                  label: Text(unread ? 'Đánh dấu đã đọc' : 'Chuyển chưa đọc'),
                  style: TextButton.styleFrom(
                    foregroundColor: unread
                        ? AppTheme.primary
                        : AppTheme.textSecondary,
                    textStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
