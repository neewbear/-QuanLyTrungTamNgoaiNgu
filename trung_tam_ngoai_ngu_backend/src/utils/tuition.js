/**
 * Quy ước học phí của trung tâm:
 * - Học phí phải hoàn tất TRƯỚC NGÀY KHAI GIẢNG của lớp.
 * - Trước ngày khai giảng: học viên đã ghi danh vẫn giữ chỗ dù chưa đóng đủ (chỉ nhắc đóng).
 * - Từ ngày khai giảng (lớp còn SAP_KHAI_GIANG hoặc DANG_HOC): chỉ học viên đã đóng đủ
 *   học phí (tổng phiếu thu >= học phí khóa) mới "đủ điều kiện học": được điểm danh,
 *   nhập điểm, xem tài liệu, nộp bài tập...; nếu chưa đủ thì bị khóa học (bi_khoa_hoc_phi).
 * - Trạng thái suy ra động từ GhiDanh + PhieuThu + LopHoc + KhoaHoc, không thêm cột mới.
 */
const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const VN_TODAY = `((${VN_NOW})::date)`;

/** Đã đóng đủ học phí: tổng phiếu thu >= học phí của khóa (học phí 0đ coi như đủ). */
function tuitionPaidSql(gd = 'gd', k = 'k') {
  return `(COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = ${gd}."GhiDanhId"), 0) >= ${k}."HocPhi")`;
}

/** Lớp đang học và đã tới ngày khai giảng (chưa kết thúc / chưa hủy). */
function classStartedSql(l = 'l') {
  return `(${l}."TrangThai" IN ('SAP_KHAI_GIANG', 'DANG_HOC') AND ${l}."KhaiGiang" <= ${VN_TODAY})`;
}

/** Học viên bị khóa học do lớp đã bắt đầu nhưng chưa hoàn tất học phí. */
function tuitionLockedSql(gd = 'gd', k = 'k', l = 'l') {
  return `(${classStartedSql(l)} AND NOT ${tuitionPaidSql(gd, k)})`;
}

/** Đủ điều kiện học (không bị khóa học phí). */
function studyEligibleSql(gd = 'gd', k = 'k', l = 'l') {
  return `(NOT ${tuitionLockedSql(gd, k, l)})`;
}

module.exports = {
  VN_NOW,
  VN_TODAY,
  tuitionPaidSql,
  classStartedSql,
  tuitionLockedSql,
  studyEligibleSql
};
