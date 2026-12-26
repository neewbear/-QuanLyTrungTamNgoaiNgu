import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';

/// Trung tâm hỗ trợ: danh sách yêu cầu đã gửi và form gửi yêu cầu mới.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  List<SupportRequest> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/ho-tro');
      if (!mounted) return;
      setState(() {
        _items = (raw as List<dynamic>)
            .map((e) => SupportRequest.fromJson(e as Map<String, dynamic>))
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
        _error = 'Không tải được yêu cầu hỗ trợ. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  Future<void> _openForm() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _SupportFormSheet(),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã gửi yêu cầu hỗ trợ tới trung tâm.')),
      );
      await _load();
    }
  }

  String _typeLabel(String? value) => supportTypeLabel(value);

  IconData _typeIcon(String? value) {
    switch (value) {
      case 'GOP_Y':
        return Icons.lightbulb_outline;
      case 'BAO_LOI':
        return Icons.bug_report_outlined;
      default:
        return Icons.support_agent_outlined;
    }
  }

  Color _typeColor(String? value) {
    switch (value) {
      case 'GOP_Y':
        return AppTheme.accent;
      case 'BAO_LOI':
        return AppTheme.danger;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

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
                      icon: Icons.support_agent_outlined,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hỗ trợ học viên',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Gửi câu hỏi, góp ý hoặc báo lỗi tới trung tâm.',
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
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _openForm,
                    icon: const Icon(Icons.add_comment_outlined, size: 19),
                    label: const Text('Gửi yêu cầu hỗ trợ'),
                  ),
                ),
              ],
            ),
          ),
          SectionTitle('Yêu cầu của bạn (${_items.length})'),
          if (_items.isEmpty)
            InfoCard(
              child: EmptyState(
                message:
                    'Bạn chưa gửi yêu cầu hỗ trợ nào. Nhấn "Gửi yêu cầu hỗ trợ" để bắt đầu.',
                icon: Icons.forum_outlined,
              ),
            )
          else
            for (final item in _items) _buildItem(item),
        ],
      ),
    );
  }

  Widget _buildItem(SupportRequest item) {
    final statusColor = supportStatusColor(item.trangThai);
    final typeColor = _typeColor(item.loai);
    final reply = (item.phanHoi ?? '').trim();
    return InfoCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(icon: _typeIcon(item.loai), color: typeColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusChip(label: _typeLabel(item.loai), color: typeColor),
                        StatusChip(
                          label: supportStatusLabel(item.trangThai),
                          color: statusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.tieuDe,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.noiDung,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Gửi lúc ${formatDateTime(item.ngayTao)}',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
          if (reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppTheme.success.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: AppTheme.success.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.reply_outlined,
                        size: 15,
                        color: AppTheme.success,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Phản hồi từ trung tâm',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    reply,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: Color(0xFF374151),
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
}

class _SupportFormSheet extends StatefulWidget {
  const _SupportFormSheet();

  @override
  State<_SupportFormSheet> createState() => _SupportFormSheetState();
}

class _SupportFormSheetState extends State<_SupportFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  String _loai = 'HO_TRO';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ApiClient.post('/client/ho-tro', {
        'loai': _loai,
        'tieu_de': _titleController.text.trim(),
        'noi_dung': _contentController.text.trim(),
      });
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Không gửi được yêu cầu. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1D5DB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Gửi yêu cầu hỗ trợ',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).pop(false),
                          tooltip: 'Đóng',
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      initialValue: _loai,
                      decoration: const InputDecoration(
                        labelText: 'Loại yêu cầu',
                        prefixIcon: Icon(Icons.category_outlined, size: 19),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'HO_TRO',
                          child: Text('Hỗ trợ học tập'),
                        ),
                        DropdownMenuItem(
                          value: 'GOP_Y',
                          child: Text('Góp ý'),
                        ),
                        DropdownMenuItem(
                          value: 'BAO_LOI',
                          child: Text('Báo lỗi'),
                        ),
                      ],
                      onChanged: _submitting
                          ? null
                          : (value) => setState(
                                () => _loai = value ?? 'HO_TRO',
                              ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _titleController,
                      enabled: !_submitting,
                      maxLength: 200,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Tiêu đề',
                        hintText: 'Ví dụ: Không xem được tài liệu lớp L19-2611',
                        prefixIcon: Icon(Icons.title, size: 19),
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.length < 5) {
                          return 'Tiêu đề phải từ 5 đến 200 ký tự';
                        }
                        if (text.length > 200) {
                          return 'Tiêu đề tối đa 200 ký tự';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _contentController,
                      enabled: !_submitting,
                      maxLines: 6,
                      minLines: 4,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'Nội dung',
                        hintText: 'Mô tả chi tiết nội dung cần hỗ trợ...',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.length < 10) {
                          return 'Nội dung phải từ 10 đến 2000 ký tự';
                        }
                        if (text.length > 2000) {
                          return 'Nội dung tối đa 2000 ký tự';
                        }
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppTheme.danger,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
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
                          : const Icon(Icons.send_outlined, size: 18),
                      label: Text(_submitting ? 'Đang gửi...' : 'Gửi yêu cầu'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
