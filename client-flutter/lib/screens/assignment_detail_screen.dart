import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';

/// Chi tiết một bài tập: đề bài, hạn nộp, bài làm đã nộp, điểm/nhận xét và
/// form nộp bài (chỉ mở khi còn hạn và bài chưa được chấm).
class AssignmentDetailScreen extends StatefulWidget {
  final int baiTapId;

  const AssignmentDetailScreen({super.key, required this.baiTapId});

  @override
  State<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<AssignmentDetailScreen> {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  Assignment? _item;
  bool _loading = true;
  String? _error;
  bool _submitting = false;
  bool _changed = false;
  bool _textFilled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _item == null;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/bai-tap/${widget.baiTapId}');
      if (!mounted) return;
      final item = Assignment.fromJson(raw as Map<String, dynamic>);
      setState(() {
        _item = item;
        _loading = false;
        if (!_textFilled) {
          _controller.text = item.noiDung ?? '';
          _textFilled = true;
        }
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
        _error = 'Không tải được chi tiết bài tập.';
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final content = _controller.text.trim();
    setState(() => _submitting = true);
    try {
      final raw = await ApiClient.post(
        '/client/bai-tap/${widget.baiTapId}/nop',
        {'noi_dung': content},
      );
      if (!mounted) return;
      final message = raw is Map && raw['message'] != null
          ? raw['message'].toString()
          : 'Nộp bài thành công';
      _controller.text = content;
      setState(() {
        _submitting = false;
        _changed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        if (e.statusCode == 409) _changed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      // Server có thể vừa đóng hạn nộp hoặc đã chấm điểm → đồng bộ lại trạng thái.
      if (e.statusCode == 409 || e.statusCode == 404) await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không nộp được bài. Vui lòng thử lại.')),
      );
    }
  }

  String _num(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết bài tập'),
          actions: [
            IconButton(
              onPressed: _submitting ? null : _load,
              tooltip: 'Làm mới',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _buildBody(),
      ),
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
        message: _error ?? 'Không tải được chi tiết bài tập.',
        onRetry: _load,
      );
    }

    final stateColor = assignmentTinhTrangColor(item.tinhTrang);
    final typeColor = assignmentTypeColor(item.loai);
    final closed = !item.conHan;
    final maxScoreText = _num(item.diemToiDa);
    String? blockReason;
    if (item.daCham) {
      blockReason = 'Bài làm đã được chấm điểm, không thể nộp lại.';
    } else if (closed) {
      blockReason = 'Bài tập đã hết hạn nộp, không thể nộp bài.';
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          InfoCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(
                      icon: assignmentTypeIcon(item.loai),
                      color: typeColor,
                      size: 46,
                      iconSize: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.tieuDe,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.maLop} • ${item.tenKhoaHoc}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusChip(label: assignmentTypeLabel(item.loai), color: typeColor),
                    StatusChip(
                      label: assignmentTinhTrangLabel(item.tinhTrang),
                      color: stateColor,
                    ),
                    StatusChip(
                      label: closed ? 'Đã đóng' : 'Đang mở',
                      color: closed ? AppTheme.textSecondary : AppTheme.success,
                    ),
                  ],
                ),
                const Divider(height: 24),
                _infoRow(
                  Icons.schedule_outlined,
                  item.hanNop == null
                      ? 'Không giới hạn thời gian nộp'
                      : 'Hạn nộp: ${formatDateTime(item.hanNop)}',
                  trailing: item.hanNop == null
                      ? null
                      : deadlineHint(item.hanNop, null),
                  trailingColor: item.conHan ? AppTheme.primary : AppTheme.danger,
                ),
                const SizedBox(height: 8),
                _infoRow(
                  Icons.grade_outlined,
                  'Điểm tối đa: $maxScoreText',
                ),
                const SizedBox(height: 8),
                _infoRow(
                  Icons.event_outlined,
                  'Ngày giao: ${formatDate(item.ngayTao)}',
                ),
                if (item.ngayNop != null) ...[
                  const SizedBox(height: 8),
                  _infoRow(
                    Icons.upload_file_outlined,
                    'Lần nộp gần nhất: ${formatDateTime(item.ngayNop)}',
                  ),
                ],
              ],
            ),
          ),
          if (item.moTa != null && item.moTa!.trim().isNotEmpty) ...[
            const SectionTitle('Đề bài'),
            InfoCard(
              child: SelectableText(
                item.moTa!.trim(),
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: Color(0xFF374151),
                ),
              ),
            ),
          ],
          if (item.daCham) ...[
            const SectionTitle('Kết quả chấm điểm'),
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IconBadge(
                        icon: Icons.verified_outlined,
                        color: AppTheme.success,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Điểm bài làm',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            Text(
                              item.diem == null
                                  ? 'Chưa có điểm'
                                  : '${_num(item.diem!)} / $maxScoreText',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.diem != null)
                        StatusChip(
                          label: item.diem! >= 8
                              ? 'Tốt'
                              : item.diem! >= 5
                                  ? 'Đạt'
                                  : 'Cần cố gắng',
                          color: item.diem! >= 8
                              ? AppTheme.success
                              : item.diem! >= 5
                                  ? AppTheme.primary
                                  : AppTheme.danger,
                        ),
                    ],
                  ),
                  const Divider(height: 22),
                  const Text(
                    'Nhận xét của giáo viên',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.nhanXet != null && item.nhanXet!.trim().isNotEmpty
                        ? item.nhanXet!.trim()
                        : 'Giáo viên chưa để lại nhận xét.',
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: Color(0xFF374151),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SectionTitle('Bài làm của bạn'),
          if (blockReason != null) ...[
            SoftBanner(
              icon: item.daCham ? Icons.lock_outline : Icons.timer_off_outlined,
              color: item.daCham ? AppTheme.success : AppTheme.danger,
              text: blockReason,
            ),
            const SizedBox(height: 10),
          ],
          if (item.daNop)
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 17,
                        color: AppTheme.success,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.daCham
                              ? 'Nội dung đã nộp'
                              : 'Đã nộp lúc ${formatDateTime(item.ngayNop)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE3ECEC)),
                    ),
                    child: SelectableText(
                      item.noiDung ?? '',
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (item.coTheNop) ...[
            if (item.daNop)
              SoftBanner(
                icon: Icons.edit_outlined,
                color: AppTheme.primary,
                text:
                    'Bạn có thể sửa và nộp lại trước khi hết hạn. Bài làm sẽ chờ giáo viên chấm lại.',
              ),
            const SizedBox(height: 10),
            Form(
              key: _formKey,
              child: InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.daNop ? 'Cập nhật bài làm' : 'Nộp bài làm',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Nhập nội dung bài làm (tối thiểu 5 ký tự, tối đa 3000 ký tự).',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _controller,
                      enabled: !_submitting,
                      maxLines: 8,
                      minLines: 5,
                      maxLength: 3000,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        hintText: 'Nhập nội dung bài làm của bạn...',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.length < 5) {
                          return 'Nội dung bài làm phải có ít nhất 5 ký tự';
                        }
                        if (text.length > 3000) {
                          return 'Nội dung bài làm tối đa 3000 ký tự';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : _submit,
                        icon: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(item.daNop
                                ? Icons.save_outlined
                                : Icons.send_outlined),
                        label: Text(
                          _submitting
                              ? 'Đang gửi...'
                              : item.daNop
                                  ? 'Cập nhật bài làm'
                                  : 'Nộp bài',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (!item.daNop) ...[
            const SizedBox(height: 10),
            InfoCard(
              child: Row(
                children: [
                  const IconBadge(
                    icon: Icons.assignment_late_outlined,
                    color: AppTheme.danger,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      blockReason ??
                          'Bài tập hiện không thể nộp. Vui lòng liên hệ giáo viên phụ trách.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String text, {
    String? trailing,
    Color trailingColor = AppTheme.textSecondary,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textSecondary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF374151),
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Text(
            trailing,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: trailingColor,
            ),
          ),
        ],
      ],
    );
  }
}
