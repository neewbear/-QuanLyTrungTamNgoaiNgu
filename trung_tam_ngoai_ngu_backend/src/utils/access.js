/**
 * Helper phân quyền cho các API quản trị nội dung lớp (thông báo, tài liệu, bài tập).
 * - ADMIN: quản lý mọi lớp.
 * - GIAO_VIEN: chỉ quản lý lớp mình được phân công giảng dạy (LopHoc.GiaoVienId).
 */
const db = require('../config/db');

function parsePositiveInt(value) {
  const n = Number(value);
  return Number.isInteger(n) && n > 0 ? n : null;
}

function isAdmin(user) {
  return !!user && user.vai_tro === 'ADMIN';
}

async function getTeacherIdByUser(user) {
  if (!user || user.vai_tro !== 'GIAO_VIEN') return null;
  const r = await db.query(
    'SELECT "GiaoVienId" FROM "GiaoVien" WHERE "NguoiDungId"=$1',
    [user.id]
  );
  return r.rows[0] ? Number(r.rows[0].GiaoVienId) : null;
}

/**
 * Kiểm tra người dùng hiện tại có quyền quản lý nội dung của lớp `lopId` không.
 * Trả về { ok, status, message, cls } — cls gồm LopHocId, MaLop, GiaoVienId, TrangThai, ten_khoa_hoc.
 */
async function assertClassManageable(queryable, user, lopId) {
  const r = await queryable.query(
    `SELECT l."LopHocId", l."MaLop", l."GiaoVienId", l."TrangThai", k."Ten" AS ten_khoa_hoc
     FROM "LopHoc" l
     JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
     WHERE l."LopHocId" = $1`,
    [lopId]
  );
  if (!r.rowCount) {
    return { ok: false, status: 404, message: 'Không tìm thấy lớp học' };
  }
  const cls = r.rows[0];
  if (isAdmin(user)) return { ok: true, cls };
  if (user && user.vai_tro === 'GIAO_VIEN') {
    const teacherId = await getTeacherIdByUser(user);
    if (!teacherId) {
      return { ok: false, status: 403, message: 'Tài khoản giáo viên chưa liên kết hồ sơ giáo viên' };
    }
    if (Number(cls.GiaoVienId) !== teacherId) {
      return { ok: false, status: 403, message: 'Bạn chỉ được quản lý nội dung lớp mình dạy' };
    }
    return { ok: true, cls };
  }
  return { ok: false, status: 403, message: 'Bạn không có quyền thực hiện chức năng này' };
}

/** Điều kiện lọc theo lớp của giáo viên (dùng cho câu SELECT danh sách). */
async function teacherClassFilter(user, alias = 'l') {
  if (isAdmin(user)) return { teacherId: null, sql: null };
  const teacherId = await getTeacherIdByUser(user);
  if (!teacherId) return { teacherId: null, sql: 'FALSE' };
  return { teacherId, sql: `${alias}."GiaoVienId" = ${teacherId}` };
}

module.exports = {
  parsePositiveInt,
  isAdmin,
  getTeacherIdByUser,
  assertClassManageable,
  teacherClassFilter
};
