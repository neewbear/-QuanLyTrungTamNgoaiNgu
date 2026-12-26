import 'package:flutter/material.dart';

/// Các mục chức năng của cổng học viên (LMS).
enum LmsSection {
  dashboard,
  courses,
  schedule,
  materials,
  assignments,
  grades,
  tuition,
  news,
  support,
  profile,
}

class SectionInfo {
  final LmsSection section;
  final String label;
  final String description;
  final IconData icon;
  final IconData selectedIcon;

  const SectionInfo({
    required this.section,
    required this.label,
    required this.description,
    required this.icon,
    required this.selectedIcon,
  });
}

const List<SectionInfo> kLmsSections = [
  SectionInfo(
    section: LmsSection.dashboard,
    label: 'Tổng quan',
    description: 'Tình hình học tập hôm nay',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  SectionInfo(
    section: LmsSection.courses,
    label: 'Khóa học',
    description: 'Khóa học & lớp sắp khai giảng',
    icon: Icons.school_outlined,
    selectedIcon: Icons.school,
  ),
  SectionInfo(
    section: LmsSection.schedule,
    label: 'Lịch học',
    description: 'Lịch theo ngày, tuần, tháng',
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month,
  ),
  SectionInfo(
    section: LmsSection.materials,
    label: 'Tài liệu',
    description: 'Giáo trình, bài đọc, bài tập',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book,
  ),
  SectionInfo(
    section: LmsSection.assignments,
    label: 'Bài tập',
    description: 'Bài tập, kiểm tra & bài đã nộp',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment,
  ),
  SectionInfo(
    section: LmsSection.grades,
    label: 'Điểm số',
    description: 'Bảng điểm & điểm tổng kết',
    icon: Icons.workspace_premium_outlined,
    selectedIcon: Icons.workspace_premium,
  ),
  SectionInfo(
    section: LmsSection.tuition,
    label: 'Học phí',
    description: 'Tình trạng thanh toán & lịch sử đóng tiền',
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet,
  ),
  SectionInfo(
    section: LmsSection.news,
    label: 'Tin tức',
    description: 'Sự kiện & thông tin trung tâm',
    icon: Icons.newspaper_outlined,
    selectedIcon: Icons.newspaper,
  ),
  SectionInfo(
    section: LmsSection.support,
    label: 'Hỗ trợ',
    description: 'Gửi yêu cầu & phản hồi',
    icon: Icons.support_agent_outlined,
    selectedIcon: Icons.support_agent,
  ),
  SectionInfo(
    section: LmsSection.profile,
    label: 'Tài khoản',
    description: 'Hồ sơ cá nhân & bảo mật',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
  ),
];

SectionInfo sectionInfo(LmsSection section) =>
    kLmsSections.firstWhere((item) => item.section == section);

/// 5 mục chính hiển thị trên thanh điều hướng dưới (mobile).
const List<LmsSection> kMobilePrimarySections = [
  LmsSection.dashboard,
  LmsSection.schedule,
  LmsSection.assignments,
  LmsSection.grades,
  LmsSection.profile,
];
