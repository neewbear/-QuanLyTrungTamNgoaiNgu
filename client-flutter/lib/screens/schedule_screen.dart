import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/class_code.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'class_detail_screen.dart';

enum _ScheduleViewMode { list, week, month }

enum _ScheduleTimeFilter { all, today, thisWeek, upcoming }

extension on _ScheduleViewMode {
  String get label {
    switch (this) {
      case _ScheduleViewMode.list:
        return 'Danh sách';
      case _ScheduleViewMode.week:
        return 'Tuần';
      case _ScheduleViewMode.month:
        return 'Tháng';
    }
  }

  IconData get icon {
    switch (this) {
      case _ScheduleViewMode.list:
        return Icons.view_agenda_outlined;
      case _ScheduleViewMode.week:
        return Icons.view_week_outlined;
      case _ScheduleViewMode.month:
        return Icons.calendar_view_month_rounded;
    }
  }
}

extension on _ScheduleTimeFilter {
  String get label {
    switch (this) {
      case _ScheduleTimeFilter.all:
        return 'Tất cả';
      case _ScheduleTimeFilter.today:
        return 'Hôm nay';
      case _ScheduleTimeFilter.thisWeek:
        return 'Tuần này';
      case _ScheduleTimeFilter.upcoming:
        return 'Sắp tới';
    }
  }
}

/// Lịch học phân theo ngày rõ ràng:
/// - Danh sách: nhóm theo từng ngày, sắp theo giờ bắt đầu, kèm trạng thái buổi + điểm danh.
/// - Tuần: lưới 7 ngày (Thứ Hai → Chủ nhật).
/// - Tháng: lưới tháng, chạm vào ngày để xem chi tiết các buổi trong ngày.
class ScheduleScreen extends StatefulWidget {
  /// Mở chi tiết lớp; nếu không truyền sẽ tự điều hướng tới [ClassDetailScreen].
  final Future<void> Function(int lopId)? onOpenClass;

  const ScheduleScreen({super.key, this.onOpenClass});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  ScheduleCalendar? _data;
  List<MyClass> _classes = [];
  bool _loading = true;
  bool _reloading = false;
  String? _error;

  _ScheduleViewMode _mode = _ScheduleViewMode.list;
  _ScheduleTimeFilter _timeFilter = _ScheduleTimeFilter.all;
  int? _classFilter;
  DateTime? _anchorDate;
  String? _selectedDay;

  @override
  void initState() {
    super.initState();
    _initialLoad();
  }

  String get _todayKey {
    final fromServer = _data?.homNay ?? '';
    if (fromServer.length >= 10) return fromServer;
    return formatDateOnly(DateTime.now());
  }

  DateTime get _todayDate => parseDateOnly(_todayKey) ?? DateTime.now();

  DateTime get _anchor => _anchorDate ?? _todayDate;

  Future<void> _initialLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get('/client/lich-hoc'),
        ApiClient.get('/client/lop-cua-toi?trang_thai=tat_ca'),
      ]);
      if (!mounted) return;
      final calendar = ScheduleCalendar.fromJson(
        results[0] as Map<String, dynamic>,
      );
      setState(() {
        _data = calendar;
        _classes = (results[1] as List<dynamic>)
            .map((e) => MyClass.fromJson(e as Map<String, dynamic>))
            .toList();
        _anchorDate = parseDateOnly(calendar.homNay) ?? DateTime.now();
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
        _error = 'Không tải được lịch học. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  (String?, String?) _rangeForMode() {
    if (_mode == _ScheduleViewMode.list) return (null, null);
    final anchor = _anchor;
    if (_mode == _ScheduleViewMode.week) {
      final start = startOfWeek(anchor);
      return (
        formatDateOnly(start),
        formatDateOnly(start.add(const Duration(days: 6))),
      );
    }
    final first = DateTime(anchor.year, anchor.month, 1);
    final last = DateTime(anchor.year, anchor.month + 1, 0);
    final gridStart = startOfWeek(first);
    final gridEnd = startOfWeek(last).add(const Duration(days: 6));
    return (formatDateOnly(gridStart), formatDateOnly(gridEnd));
  }

  Future<void> _load() async {
    final range = _rangeForMode();
    final params = <String>[];
    if (range.$1 != null && range.$2 != null) {
      params.add('tu_ngay=${range.$1}');
      params.add('den_ngay=${range.$2}');
    }
    if (_classFilter != null) params.add('lop_id=$_classFilter');
    final path =
        '/client/lich-hoc${params.isEmpty ? '' : '?${params.join('&')}'}';
    setState(() {
      _reloading = true;
      _error = null;
    });
    try {
      final raw = await ApiClient.get(path);
      if (!mounted) return;
      setState(() {
        _data = ScheduleCalendar.fromJson(raw as Map<String, dynamic>);
        _reloading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_data == null) {
        setState(() {
          _error = e.message;
          _reloading = false;
        });
      } else {
        setState(() => _reloading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (!mounted) return;
      if (_data == null) {
        setState(() {
          _error = 'Không tải được lịch học. Vui lòng thử lại.';
          _reloading = false;
        });
      } else {
        setState(() => _reloading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tải được lịch học.')),
        );
      }
    }
  }

  void _changeMode(_ScheduleViewMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _selectedDay = null;
      _anchorDate ??= _todayDate;
    });
    _load();
  }

  void _changeTimeFilter(_ScheduleTimeFilter filter) {
    if (_timeFilter == filter) return;
    setState(() => _timeFilter = filter);
  }

  void _changeClassFilter(int? lopId) {
    if (_classFilter == lopId) return;
    setState(() => _classFilter = lopId);
    _load();
  }

  void _clearFilters() {
    final changedClass = _classFilter != null;
    setState(() => _timeFilter = _ScheduleTimeFilter.all);
    if (changedClass) {
      _changeClassFilter(null);
    }
  }

  void _goToday() {
    final today = _todayDate;
    setState(() {
      _anchorDate = today;
      if (_mode == _ScheduleViewMode.month) {
        _selectedDay = formatDateOnly(today);
      }
    });
    _load();
  }

  void _moveRange(int delta) {
    final anchor = _anchor;
    if (_mode == _ScheduleViewMode.week) {
      setState(() => _anchorDate = anchor.add(Duration(days: 7 * delta)));
    } else if (_mode == _ScheduleViewMode.month) {
      setState(() {
        _anchorDate = DateTime(anchor.year, anchor.month + delta, 1);
        _selectedDay = null;
      });
    } else {
      return;
    }
    _load();
  }

  Future<void> _openClass(int lopId) async {
    if (lopId <= 0) return;
    if (widget.onOpenClass != null) {
      await widget.onOpenClass!(lopId);
    } else {
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ClassDetailScreen(lopId: lopId)),
      );
    }
    if (mounted) await _load();
  }

  // ---------------------------------------------------------------------
  // LỌC DỮ LIỆU
  // ---------------------------------------------------------------------

  bool _matchesTimeFilter(ScheduleEntry entry) {
    final today = _todayDate;
    final date = entry.date;
    switch (_timeFilter) {
      case _ScheduleTimeFilter.all:
        return true;
      case _ScheduleTimeFilter.today:
        return entry.dateKey == _todayKey;
      case _ScheduleTimeFilter.thisWeek:
        if (date == null) return false;
        final start = startOfWeek(today);
        final end = start.add(const Duration(days: 6));
        final d = dateOnlyDateTime(date);
        return !d.isBefore(start) && !d.isAfter(end);
      case _ScheduleTimeFilter.upcoming:
        return !entry.laHuy && (entry.dangDienRa || entry.sapDienRa);
    }
  }

  List<ScheduleEntry> get _filteredEntries {
    final source = _data?.buoi ?? const <ScheduleEntry>[];
    final list = source.where((e) {
      if (_classFilter != null && e.lopId != _classFilter) return false;
      return _matchesTimeFilter(e);
    }).toList();
    list.sort((a, b) {
      final byDate = a.dateKey.compareTo(b.dateKey);
      if (byDate != 0) return byDate;
      final byTime = a.startHm.compareTo(b.startHm);
      if (byTime != 0) return byTime;
      return a.maLop.compareTo(b.maLop);
    });
    return list;
  }

  Map<String, List<ScheduleEntry>> _groupByDay(List<ScheduleEntry> entries) {
    final map = <String, List<ScheduleEntry>>{};
    for (final entry in entries) {
      map.putIfAbsent(entry.dateKey, () => []).add(entry);
    }
    return map;
  }

  String _nowText(String raw) {
    final text = raw.trim();
    if (text.length >= 16) {
      final hm = text.substring(11, 16);
      final date = formatDate(text);
      return '$hm • $date';
    }
    return text.isEmpty ? '--' : text;
  }

  // ---------------------------------------------------------------------
  // GIAO DIỆN
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) return const LoadingView();
    if (_error != null && _data == null) {
      return ErrorState(message: _error!, onRetry: _initialLoad);
    }
    final data = _data;
    if (data == null) {
      return ErrorState(
        message: _error ?? 'Không tải được lịch học.',
        onRetry: _load,
      );
    }

    final entries = _filteredEntries;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildHero(data, entries),
          const SizedBox(height: 12),
          _buildControls(data, entries),
          if (_reloading)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(4)),
                child: LinearProgressIndicator(minHeight: 3),
              ),
            ),
          const SizedBox(height: 8),
          if (_mode == _ScheduleViewMode.list)
            ..._buildListView(entries, data)
          else if (_mode == _ScheduleViewMode.week)
            ..._buildWeekView(entries, data)
          else
            ..._buildMonthView(entries, data),
        ],
      ),
    );
  }

  // ------------------------------- HERO -------------------------------

  Widget _buildHero(ScheduleCalendar data, List<ScheduleEntry> entries) {
    final today = _todayDate;
    final todayCount = entries.where((e) => e.dateKey == _todayKey).length;
    final upcomingCount = entries
        .where((e) => !e.laHuy && (e.dangDienRa || e.sapDienRa))
        .length;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppTheme.primaryDark,
            AppTheme.primary,
            AppTheme.primaryLight,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(right: -36, top: -46, child: _decorCircle(146, 0.08)),
          Positioned(right: 44, bottom: -62, child: _decorCircle(126, 0.06)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Lịch học',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatDayHeading(today),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.86),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _reloading ? null : _load,
                      tooltip: 'Làm mới',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white54,
                      ),
                      icon: _reloading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded, size: 21),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: Color(0xFFF3D58C),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Bây giờ • ${_nowText(data.bayGio)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _heroStat('Buổi học', '${entries.length}')),
                    const SizedBox(width: 8),
                    Expanded(child: _heroStat('Hôm nay', '$todayCount')),
                    const SizedBox(width: 8),
                    Expanded(child: _heroStat('Sắp tới', '$upcomingCount')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _decorCircle(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }

  Widget _heroStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------ ĐIỀU KHIỂN ------------------------------

  Widget _buildControls(ScheduleCalendar data, List<ScheduleEntry> entries) {
    final today = _todayDate;
    final start = startOfWeek(today);
    final end = start.add(const Duration(days: 6));
    final anchor = _anchor;
    String rangeText;
    String rangeSubtitle;
    if (_mode == _ScheduleViewMode.list) {
      rangeText = '${formatDate(data.tuNgay)} – ${formatDate(data.denNgay)}';
      rangeSubtitle =
          'Tuần này • ${formatDate(formatDateOnly(start))} – ${formatDate(formatDateOnly(end))}';
    } else if (_mode == _ScheduleViewMode.week) {
      final ws = startOfWeek(anchor);
      final we = ws.add(const Duration(days: 6));
      rangeText = '${formatDateNumeric(ws)} – ${formatDateNumeric(we)}';
      rangeSubtitle = '${entries.length} buổi học trong tuần';
    } else {
      rangeText =
          'Tháng ${anchor.month.toString().padLeft(2, '0')}/${anchor.year}';
      rangeSubtitle = '${entries.length} buổi học trong tháng';
    }

    final hasActiveFilter =
        _classFilter != null || _timeFilter != _ScheduleTimeFilter.all;

    return InfoCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chuyển chế độ xem: Danh sách / Tuần / Tháng
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.soft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                for (final mode in _ScheduleViewMode.values)
                  Expanded(
                    child: _ModeSegment(
                      label: mode.label,
                      icon: mode.icon,
                      selected: _mode == mode,
                      onTap: () => _changeMode(mode),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Điều hướng khoảng thời gian
          Row(
            children: [
              if (_mode != _ScheduleViewMode.list) ...[
                _navButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: _mode == _ScheduleViewMode.week
                      ? 'Tuần trước'
                      : 'Tháng trước',
                  onTap: () => _moveRange(-1),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Column(
                  children: [
                    Text(
                      rangeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rangeSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_mode != _ScheduleViewMode.list) ...[
                const SizedBox(width: 6),
                _navButton(
                  icon: Icons.chevron_right_rounded,
                  tooltip: _mode == _ScheduleViewMode.week
                      ? 'Tuần sau'
                      : 'Tháng sau',
                  onTap: () => _moveRange(1),
                ),
              ],
              const SizedBox(width: 6),
              _todayButton(),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.filter_alt_outlined,
                size: 16,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 5),
              const Text(
                'Bộ lọc',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryDark,
                ),
              ),
              const Spacer(),
              if (hasActiveFilter)
                InkWell(
                  onTap: _reloading ? null : _clearFilters,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.restart_alt_rounded,
                          size: 14,
                          color: AppTheme.danger,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Xóa lọc',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int?>(
            key: ValueKey('class-filter-${_classFilter ?? 'all'}'),
            initialValue: _classFilter,
            isExpanded: true,
            icon: const Icon(
              Icons.expand_more_rounded,
              color: AppTheme.primaryDark,
            ),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111827),
            ),
            decoration: InputDecoration(
              labelText: 'Lọc theo lớp',
              prefixIcon: const Icon(Icons.school_outlined, size: 19),
              filled: true,
              fillColor: AppTheme.bg,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE3ECEC)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppTheme.primary,
                  width: 1.5,
                ),
              ),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Tất cả lớp học'),
              ),
              for (final item in _classes)
                DropdownMenuItem<int?>(
                  value: item.lopId,
                  child: Text(
                    '${item.maLop} • ${item.tenKhoaHoc} (${classStatusLabel(item.trangThaiLop)})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
            onChanged: _changeClassFilter,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Padding(
                padding: EdgeInsets.only(right: 2),
                child: Text(
                  'Thời gian',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              for (final filter in _ScheduleTimeFilter.values)
                _TimeChip(
                  label: filter.label,
                  selected: _timeFilter == filter,
                  onTap: () => _changeTimeFilter(filter),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _navButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppTheme.soft,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: _reloading ? null : onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 21, color: AppTheme.primaryDark),
          ),
        ),
      ),
    );
  }

  Widget _todayButton() {
    return Material(
      color: AppTheme.soft,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: _reloading ? null : _goToday,
        borderRadius: BorderRadius.circular(10),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.my_location_rounded,
                size: 14,
                color: AppTheme.primary,
              ),
              SizedBox(width: 4),
              Text(
                'Hôm nay',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------ DANH SÁCH ------------------------------

  List<Widget> _buildListView(
    List<ScheduleEntry> entries,
    ScheduleCalendar data,
  ) {
    if (entries.isEmpty) {
      return [
        InfoCard(
          child: EmptyState(
            message: _timeFilter == _ScheduleTimeFilter.upcoming
                ? 'Không còn buổi học sắp tới trong khoảng thời gian này.'
                : 'Không có buổi học nào phù hợp bộ lọc.',
            icon: Icons.event_busy_outlined,
          ),
        ),
      ];
    }
    final grouped = _groupByDay(entries);
    final keys = grouped.keys.toList()..sort();
    final widgets = <Widget>[];
    for (final key in keys) {
      final dayEntries = grouped[key]!;
      final date = parseDateOnly(key);
      widgets.add(_buildDayHeader(key, date, dayEntries.length));
      for (final entry in dayEntries) {
        widgets.add(_buildEntryCard(entry, isToday: key == _todayKey));
      }
      widgets.add(const SizedBox(height: 6));
    }
    return widgets;
  }

  Widget _buildDayHeader(String dateKey, DateTime? date, int count) {
    final isToday = dateKey == _todayKey;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 9),
      child: Row(
        children: [
          Container(
            width: 46,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isToday
                    ? const [AppTheme.primaryLight, AppTheme.primary]
                    : const [AppTheme.primary, AppTheme.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.22),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  date != null ? date.day.toString().padLeft(2, '0') : '--',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                  ),
                ),
                Text(
                  date != null ? 'Thg ${date.month}' : '',
                  style: const TextStyle(
                    color: Color(0xDDFFFFFF),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        date != null ? formatDayHeading(date) : dateKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                    if (isToday) ...[
                      const SizedBox(width: 6),
                      const StatusChip(
                        label: 'Hôm nay',
                        color: AppTheme.accent,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$count buổi học',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeBlock(ScheduleEntry entry, Color color) {
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            entry.startHm,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1.1,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.5),
            child: Container(
              width: 14,
              height: 1.5,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          Text(
            entry.endHm,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCard(ScheduleEntry entry, {bool isToday = false}) {
    final stateColor = scheduleStateColor(entry.stateKey);
    final attendanceLabel = attendanceStatusLabelVi(entry.diemDanh);
    final attendanceColor = attendanceStatusColor(entry.diemDanh);
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isToday
              ? stateColor.withValues(alpha: 0.35)
              : const Color(0xFFE3ECEC),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0E4F5C),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4,
            child: ColoredBox(color: stateColor),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _openClass(entry.lopId),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 11, 8, 11),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTimeBlock(entry, stateColor),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Text(
                                    entry.tenKhoaHoc,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      height: 1.25,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              StatusChip(
                                label: scheduleStateLabel(entry.stateKey),
                                color: stateColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              ClassCodeChip(entry.maLop),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Buổi ${entry.soThuTu}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.meeting_room_outlined,
                                size: 14,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                entry.tenPhong,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Icon(
                                Icons.person_outline_rounded,
                                size: 14,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  entry.tenGiaoVien,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (entry.laHuy) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.danger.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.event_busy_rounded,
                                    size: 15,
                                    color: AppTheme.danger,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      entry.ghiChu != null &&
                                              entry.ghiChu!.trim().isNotEmpty
                                          ? 'Lịch nghỉ: ${entry.ghiChu!.trim()}'
                                          : 'Buổi học đã bị hủy.',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        height: 1.3,
                                        color: AppTheme.danger,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (attendanceLabel != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: attendanceColor.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 3,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Icon(
                                    Icons.fact_check_outlined,
                                    size: 14,
                                    color: attendanceColor,
                                  ),
                                  const Text(
                                    'Điểm danh:',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  StatusChip(
                                    label: attendanceLabel,
                                    color: attendanceColor,
                                  ),
                                  if (entry.ghiChuDiemDanh != null &&
                                      entry.ghiChuDiemDanh!.trim().isNotEmpty)
                                    Text(
                                      entry.ghiChuDiemDanh!.trim(),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ] else if (!entry.daHoc &&
                              !entry.laHuy &&
                              isToday) ...[
                            const SizedBox(height: 6),
                            const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.hourglass_bottom_rounded,
                                  size: 13,
                                  color: AppTheme.textSecondary,
                                ),
                                SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'Chưa điểm danh — buổi học chưa kết thúc.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 2, left: 2),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------- TUẦN --------------------------------

  List<Widget> _buildWeekView(
    List<ScheduleEntry> entries,
    ScheduleCalendar data,
  ) {
    final anchor = _anchor;
    final weekStart = startOfWeek(anchor);
    final days = List.generate(7, (i) => weekStart.add(Duration(days: i)));
    final grouped = _groupByDay(entries);
    return [
      LayoutBuilder(
        builder: (context, constraints) {
          const gap = 8.0;
          final isWide = constraints.maxWidth >= 980;
          final colWidth = isWide
              ? (constraints.maxWidth - gap * 6) / 7
              : 172.0;
          final row = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < days.length; i += 1) ...[
                if (i > 0) const SizedBox(width: gap),
                SizedBox(
                  width: colWidth,
                  child: _buildWeekColumn(
                    days[i],
                    grouped[formatDateOnly(days[i])] ?? const [],
                  ),
                ),
              ],
            ],
          );
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: row,
          );
        },
      ),
    ];
  }

  Widget _buildWeekColumn(DateTime day, List<ScheduleEntry> entries) {
    final key = formatDateOnly(day);
    final isToday = key == _todayKey;
    final isWeekend = day.weekday >= 6;
    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isToday ? AppTheme.soft.withValues(alpha: 0.65) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isToday ? AppTheme.primary : const Color(0xFFE3ECEC),
          width: isToday ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0E4F5C),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            decoration: BoxDecoration(
              gradient: isToday
                  ? const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: isToday
                  ? null
                  : isWeekend
                  ? const Color(0xFFFBF7EE)
                  : AppTheme.soft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              children: [
                Text(
                  weekdayName(day.weekday),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isToday
                        ? Colors.white
                        : isWeekend
                        ? const Color(0xFF8A5A00)
                        : AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  formatDateNumeric(day),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isToday
                        ? const Color(0xDDFFFFFF)
                        : AppTheme.textSecondary,
                  ),
                ),
                if (entries.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: isToday
                          ? Colors.white.withValues(alpha: 0.2)
                          : AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${entries.length} buổi',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: isToday ? Colors.white : AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Column(
                children: [
                  Icon(
                    Icons.event_available_outlined,
                    size: 18,
                    color: Color(0xFFB6C2C6),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Không có buổi học',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10.5, color: Color(0xFF9CA3AF)),
                  ),
                ],
              ),
            )
          else
            for (final entry in entries) _buildWeekEntry(entry),
        ],
      ),
    );
  }

  Widget _buildWeekEntry(ScheduleEntry entry) {
    final color = scheduleStateColor(entry.stateKey);
    final classColor = languageInfoForClassCode(entry.maLop).color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Material(
          color: color.withValues(alpha: 0.07),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3.5,
                child: ColoredBox(color: classColor),
              ),
              InkWell(
                onTap: () => _openClass(entry.lopId),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 7, 8, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded, size: 12, color: color),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              '${entry.startHm} – ${entry.endHm}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: languageInfoForClassCode(entry.maLop)
                                  .color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              entry.maLop,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: languageInfoForClassCode(entry.maLop)
                                    .color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        entry.tenKhoaHoc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          height: 1.25,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${entry.tenPhong} • ${scheduleStateLabel(entry.stateKey)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------- THÁNG --------------------------------

  List<Widget> _buildMonthView(
    List<ScheduleEntry> entries,
    ScheduleCalendar data,
  ) {
    final anchor = _anchor;
    final first = DateTime(anchor.year, anchor.month, 1);
    final last = DateTime(anchor.year, anchor.month + 1, 0);
    final gridStart = startOfWeek(first);
    final gridEnd = startOfWeek(last).add(const Duration(days: 6));
    final totalDays = gridEnd.difference(gridStart).inDays + 1;
    final grouped = _groupByDay(entries);
    final todayKey = _todayKey;
    final selectedKey =
        _selectedDay ??
        (todayKey.compareTo(formatDateOnly(gridStart)) >= 0 &&
                todayKey.compareTo(formatDateOnly(gridEnd)) <= 0
            ? todayKey
            : formatDateOnly(first));

    final weeks = <Widget>[];
    for (var i = 0; i < totalDays; i += 7) {
      final rowChildren = <Widget>[];
      for (var j = 0; j < 7; j += 1) {
        final day = gridStart.add(Duration(days: i + j));
        final key = formatDateOnly(day);
        rowChildren.add(
          Expanded(
            child: _buildMonthCell(
              day,
              key,
              grouped[key] ?? const [],
              inMonth: day.month == anchor.month && day.year == anchor.year,
              isToday: key == todayKey,
              selected: key == selectedKey,
              onSelect: () => setState(() => _selectedDay = key),
            ),
          ),
        );
      }
      weeks.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rowChildren,
          ),
        ),
      );
    }

    final selectedDate = parseDateOnly(selectedKey);
    final selectedEntries = grouped[selectedKey] ?? const <ScheduleEntry>[];
    return [
      InfoCard(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        child: Column(
          children: [
            Row(
              children: [
                for (var w = 1; w <= 7; w += 1)
                  Expanded(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: w >= 6
                              ? const Color(0xFFFBF3E2)
                              : AppTheme.soft,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          w == 7 ? 'CN' : 'T$w',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: w >= 6
                                ? const Color(0xFF9A6B12)
                                : AppTheme.primaryDark,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            ...weeks,
          ],
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              selectedDate == null
                  ? 'Buổi học trong ngày'
                  : 'Buổi học • ${formatDayHeading(selectedDate)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
          ),
          const SizedBox(width: 6),
          StatusChip(
            label: '${selectedEntries.length} buổi',
            color: selectedEntries.isEmpty
                ? AppTheme.textSecondary
                : AppTheme.primary,
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (selectedEntries.isEmpty)
        const InfoCard(
          child: EmptyState(
            message: 'Không có buổi học trong ngày này.',
            icon: Icons.event_available_outlined,
          ),
        )
      else
        for (final entry in selectedEntries)
          _buildEntryCard(entry, isToday: selectedKey == _todayKey),
    ];
  }

  Widget _buildMonthCell(
    DateTime day,
    String key,
    List<ScheduleEntry> entries, {
    required bool inMonth,
    required bool isToday,
    required bool selected,
    required VoidCallback onSelect,
  }) {
    final dayNumberColor = isToday
        ? Colors.white
        : !inMonth
        ? const Color(0xFFB0BAC0)
        : const Color(0xFF111827);
    final bg = selected
        ? AppTheme.primary.withValues(alpha: 0.09)
        : isToday
        ? AppTheme.soft
        : inMonth
        ? Colors.white
        : const Color(0xFFF7FAFA);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onSelect,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? AppTheme.primary
                    : isToday
                    ? AppTheme.primary.withValues(alpha: 0.45)
                    : const Color(0xFFE8EEEE),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 23,
                    height: 23,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isToday ? AppTheme.primary : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isToday || selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: dayNumberColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                for (final entry in entries.take(2))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Tooltip(
                      message:
                          '${entry.startHm} • ${entry.maLop} • ${entry.tenKhoaHoc}',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheduleStateColor(entry.stateKey)
                              .withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: languageInfoForClassCode(entry.maLop)
                                    .color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                entry.startHm,
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: scheduleStateColor(entry.stateKey),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (entries.length > 2)
                  Text(
                    '+${entries.length - 2}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// WIDGET CON DÙNG TRONG MÀN LỊCH HỌC
// =====================================================================

class _ModeSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AppTheme.primaryDark,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppTheme.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TimeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.primary : AppTheme.bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppTheme.primary : const Color(0xFFE3ECEC),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.primaryDark,
            ),
          ),
        ),
      ),
    );
  }
}
