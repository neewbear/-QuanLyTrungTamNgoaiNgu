/**
 * Bộ 25+ test case thật cho đồ án INT4211 - chạy với backend đang hoạt động.
 * Cách chạy: node scripts/test-25-cases.js
 * Có thể đổi API: set API_URL=https://... && node scripts/test-25-cases.js
 */
const BASE = process.env.API_URL || 'http://127.0.0.1:3000';

let pass = 0;
let fail = 0;
const results = [];

function check(name, condition, detail = '') {
  if (condition) {
    pass++;
    results.push({ name, ok: true, detail });
    console.log(`PASS  ${name}${detail ? '  [' + detail + ']' : ''}`);
  } else {
    fail++;
    results.push({ name, ok: false, detail });
    console.log(`FAIL  ${name}${detail ? '  [' + detail + ']' : ''}`);
  }
}

async function request(method, path, { token, body } = {}) {
  const res = await fetch(BASE + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {})
    },
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await res.text();
  let data = null;
  try { data = text ? JSON.parse(text) : null; } catch (_) { data = text; }
  return { status: res.status, data };
}

const login = (ten_dang_nhap, mat_khau) =>
  request('POST', '/auth/dang-nhap', { body: { ten_dang_nhap, mat_khau } });

(async () => {
  // 1-5: Health + đăng nhập 4 vai trò
  const health = await request('GET', '/health');
  check('TC01 GET /health trả 200', health.status === 200 && health.data.status === 'ok',
    `HTTP ${health.status}`);

  const admin = await login('admin', 'Admin@123');
  check('TC02 Đăng nhập ADMIN', admin.status === 200 && admin.data.user.vai_tro === 'ADMIN',
    `HTTP ${admin.status}`);

  const teacher = await login('giaovien01', 'GiaoVien@123');
  check('TC03 Đăng nhập GIÁO VIÊN', teacher.status === 200 && teacher.data.user.vai_tro === 'GIAO_VIEN',
    `HTTP ${teacher.status}`);

  const student = await login('hocvien001', 'HocVien@123');
  check('TC04 Đăng nhập HỌC VIÊN', student.status === 200 && student.data.user.vai_tro === 'HOC_VIEN',
    `HTTP ${student.status}`);

  const parent = await login('phuhuynh1', 'PhuHuynh@123');
  check('TC05 Đăng nhập PHỤ HUYNH', parent.status === 200 && parent.data.user.vai_tro === 'PHU_HUYNH',
    `HTTP ${parent.status}`);

  const A = admin.data.token;
  const T = teacher.data.token;
  const S = student.data.token;

  // 6-11: Phân quyền
  const wrong = await login('admin', 'sai-mat-khau');
  check('TC06 Sai mật khẩu bị từ chối 401', wrong.status === 401, `HTTP ${wrong.status}`);

  const studentStaffApi = await request('GET', '/hoc-vien', { token: S });
  check('TC07 HỌC VIÊN gọi API quản trị bị chặn 403', studentStaffApi.status === 403,
    `HTTP ${studentStaffApi.status}`);

  const teacherStudents = await request('GET', '/hoc-vien', { token: T });
  check('TC08 GIÁO VIÊN xem được học viên lớp mình', teacherStudents.status === 200,
    `HTTP ${teacherStudents.status}, ${Array.isArray(teacherStudents.data) ? teacherStudents.data.length : 0} học viên`);

  const adminDashboard = await request('GET', '/dashboard', { token: A });
  check('TC09 ADMIN xem dashboard', adminDashboard.status === 200,
    `HTTP ${adminDashboard.status}`);

  const teacherDashboard = await request('GET', '/dashboard', { token: T });
  check('TC10 GIÁO VIÊN xem dashboard', teacherDashboard.status === 200,
    `HTTP ${teacherDashboard.status}`);

  const studentDashboard = await request('GET', '/dashboard', { token: S });
  check('TC11 HỌC VIÊN không được xem dashboard 403', studentDashboard.status === 403,
    `HTTP ${studentDashboard.status}`);

  // 12-15: CRUD khóa học
  const courses = await request('GET', '/khoa-hoc', { token: A });
  check('TC12 Danh sách khóa học có 6 bản ghi', courses.status === 200 && courses.data.length === 6,
    `HTTP ${courses.status}, ${courses.data.length} khóa`);

  const suffix = Date.now().toString().slice(-6);
  const createdCourse = await request('POST', '/khoa-hoc', {
    token: A,
    body: {
      mon_id: 1,
      ten: 'Khóa kiểm thử ' + suffix,
      trinh_do: 'Test',
      so_buoi: 10,
      hoc_phi: 1000000
    }
  });
  const courseId = createdCourse.data && createdCourse.data.id;
  check('TC13 Tạo khóa học mới', createdCourse.status === 201 && !!courseId,
    `HTTP ${createdCourse.status}, id=${courseId}`);

  const updatedCourse = await request('PUT', `/khoa-hoc/${courseId}`, {
    token: A,
    body: {
      mon_id: 1,
      ten: 'Khóa kiểm thử đã sửa ' + suffix,
      trinh_do: 'Test 2',
      so_buoi: 12,
      hoc_phi: 1200000
    }
  });
  check('TC14 Cập nhật khóa học', updatedCourse.status === 200,
    `HTTP ${updatedCourse.status}`);

  const deletedCourse = await request('DELETE', `/khoa-hoc/${courseId}`, { token: A });
  check('TC15 Xóa khóa học vừa tạo', deletedCourse.status === 200,
    `HTTP ${deletedCourse.status}`);

  // 16-21: lớp học + chặn trùng lịch
  const classes = await request('GET', '/lop-hoc', { token: A });
  const hasSchedule = classes.status === 200 &&
    classes.data.length === 20 && Array.isArray(classes.data[0].lich) && classes.data[0].lich.length === 2;
  check('TC16 Danh sách 20 lớp kèm lịch học', hasSchedule,
    `HTTP ${classes.status}, ${classes.data.length} lớp, lịch=${classes.data[0] && classes.data[0].lich.length}`);

  const base = classes.data[0];
  const slot = base.lich[0];
  const SUBJECT_PREFIX = {
    'Tiếng Anh': 'ENG', 'Tin học': 'IT', 'Tiếng Nhật': 'JP',
    'Tiếng Hàn': 'KR', 'Tiếng Trung': 'CN', 'Tiếng Pháp': 'FR'
  };
  const basePrefix = SUBJECT_PREFIX[base.ten_mon] || 'ENG';
  const baseYear = String(base.khai_giang).slice(0, 4);
  const seqA = String((Number(suffix.slice(-2)) % 40) + 11).padStart(2, '0');
  const seqB = String((Number(suffix.slice(-2)) % 40) + 52).padStart(2, '0');
  const seqC = String((Number(suffix.slice(-1)) + 1) + (Number(suffix.slice(-2)) % 4) * 15).padStart(2, '0');
  const bodyBase = {
    khoa_hoc_id: base.khoa_hoc_id,
    ma_lop: `${basePrefix}1-${seqC}-${baseYear}`,
    giao_vien_id: base.giao_vien_id,
    phong_id: base.phong_id,
    si_so_toi_da: 30,
    khai_giang: base.khai_giang,
    be_giang: base.be_giang,
    lich: [{
      thu_trong_tuan: slot.thu_trong_tuan,
      gio_bat_dau: slot.gio_bat_dau,
      gio_ket_thuc: slot.gio_ket_thuc
    }]
  };

  const roomConflict = await request('POST', '/lop-hoc', {
    token: A,
    body: { ...bodyBase, giao_vien_id: 2 }
  });
  check('TC17 Chặn trùng phòng học theo khung giờ', roomConflict.status === 409,
    `HTTP ${roomConflict.status}, ${roomConflict.data && roomConflict.data.message}`);

  const teacherConflict = await request('POST', '/lop-hoc', {
    token: A,
    body: { ...bodyBase, phong_id: 1 }
  });
  check('TC18 Chặn trùng giáo viên theo khung giờ', teacherConflict.status === 409,
    `HTTP ${teacherConflict.status}, ${teacherConflict.data && teacherConflict.data.message}`);

  const rooms = await request('GET', '/phong-hoc', { token: A });
  const roomFree = rooms.data.find((r) => r.id !== base.phong_id) || rooms.data[0];
  const newClass = await request('POST', '/lop-hoc', {
    token: A,
    body: {
      khoa_hoc_id: 6,
      ma_lop: `FR1-${seqA}-2028`,
      giao_vien_id: 2,
      phong_id: roomFree.id,
      si_so_toi_da: 30,
      khai_giang: '2028-01-10',
      be_giang: '2028-03-10',
      lich: [
        { thu_trong_tuan: 2, gio_bat_dau: '06:00', gio_ket_thuc: '07:00' },
        { thu_trong_tuan: 5, gio_bat_dau: '06:00', gio_ket_thuc: '07:00' }
      ]
    }
  });
  const testClassId = newClass.data && newClass.data.data && newClass.data.data.id;
  check('TC19 Tạo lớp mới với 2 slot lịch', newClass.status === 201 && !!testClassId,
    `HTTP ${newClass.status}, id=${testClassId}`);

  const updateClass = await request('PUT', `/lop-hoc/${testClassId}`, {
    token: A,
    body: {
      khoa_hoc_id: 6,
      ma_lop: `FR1-${seqA}-2028`,
      giao_vien_id: 2,
      phong_id: roomFree.id,
      si_so_toi_da: 28,
      khai_giang: '2028-01-10',
      be_giang: '2028-03-10',
      lich: [
        { thu_trong_tuan: 2, gio_bat_dau: '06:00', gio_ket_thuc: '07:00' },
        { thu_trong_tuan: 5, gio_bat_dau: '06:00', gio_ket_thuc: '07:00' }
      ]
    }
  });
  check('TC20 Sửa lớp học', updateClass.status === 200, `HTTP ${updateClass.status}`);

  const deleteClass = await request('DELETE', `/lop-hoc/${testClassId}`, { token: A });
  check('TC21 Xóa lớp học vừa tạo', deleteClass.status === 200, `HTTP ${deleteClass.status}`);

  // 22-27: sĩ số, ghi danh, học phí
  const capClass = await request('POST', '/lop-hoc', {
    token: A,
    body: {
      khoa_hoc_id: 6,
      ma_lop: `FR1-${seqB}-2028`,
      giao_vien_id: 3,
      phong_id: roomFree.id,
      si_so_toi_da: 1,
      khai_giang: '2028-04-10',
      be_giang: '2028-06-10',
      lich: [{ thu_trong_tuan: 3, gio_bat_dau: '06:00', gio_ket_thuc: '07:00' }]
    }
  });
  const capClassId = capClass.data && capClass.data.data && capClass.data.data.id;
  check('TC22 Tạo lớp sĩ số tối đa = 1', capClass.status === 201 && !!capClassId,
    `HTTP ${capClass.status}, id=${capClassId}`);

  const enroll1 = await request('POST', '/hoc-vien/ghi-danh', {
    token: A, body: { hoc_vien_id: 1, lop_id: capClassId }
  });
  const enroll1Id = enroll1.data && enroll1.data.id;
  check('TC23 Ghi danh học viên thứ nhất', enroll1.status === 201,
    `HTTP ${enroll1.status}, ghiDanhId=${enroll1Id}`);

  const enroll2 = await request('POST', '/hoc-vien/ghi-danh', {
    token: A, body: { hoc_vien_id: 2, lop_id: capClassId }
  });
  check('TC24 Chặn ghi danh vượt sĩ số', enroll2.status === 409,
    `HTTP ${enroll2.status}, ${enroll2.data && enroll2.data.message}`);

  const enrollDup = await request('POST', '/hoc-vien/ghi-danh', {
    token: A, body: { hoc_vien_id: 1, lop_id: capClassId }
  });
  check('TC25 Chặn ghi danh trùng học viên/lớp', enrollDup.status === 409,
    `HTTP ${enrollDup.status}`);

  const receipt = await request('POST', '/phieu-thu', {
    token: A,
    body: { ghi_danh_id: enroll1Id, so_tien: 500000, hinh_thuc: 'TIEN_MAT' }
  });
  check('TC26 Tạo phiếu thu học phí', receipt.status === 201,
    `HTTP ${receipt.status}, id=${receipt.data && receipt.data.id}`);

  const deletePaidEnrollment = await request('DELETE', `/hoc-vien/ghi-danh/${enroll1Id}`, { token: A });
  check('TC27 Chặn xóa ghi danh đã có phiếu thu', deletePaidEnrollment.status === 409,
    `HTTP ${deletePaidEnrollment.status}`);

  const debts = await request('GET', `/cong-no?lop=${capClassId}`, { token: A });
  check('TC28 Công nợ cập nhật sau khi thu tiền', debts.status === 200 &&
    debts.data.some((d) => Number(d.da_dong) === 500000),
    `HTTP ${debts.status}, ${debts.data.length} dòng`);

  // 29-31: điểm danh (chọn lớp đang học lâu nhất để có buổi đã kết thúc + ghi danh DangHoc + đủ điều kiện nhập điểm)
  const activeClasses = classes.data
    .filter((c) => c.trang_thai === 'DANG_HOC')
    .sort((a, b) => String(a.khai_giang).localeCompare(String(b.khai_giang)));
  const attendClass = activeClasses[0] || base;
  const classStudents = await request('GET', `/lop-hoc/${attendClass.id}/hoc-vien`, { token: A });
  const firstStudent = classStudents.data && classStudents.data[0];
  const sessions = await request('GET', `/buoi-hoc?lop=${attendClass.id}`, { token: A });
  const firstSession = (sessions.data || []).find((s) => s.da_ket_thuc === true) || (sessions.data || [])[0];
  const attendance = await request('POST', '/diem-danh', {
    token: A,
    body: {
      buoi_hoc_id: firstSession && firstSession.id,
      danh_sach: [{
        hoc_vien_id: firstStudent && firstStudent.hoc_vien_id,
        trang_thai: 'CoMat',
        ghi_chu: 'Điểm danh kiểm thử'
      }]
    }
  });
  check('TC29 Lưu điểm danh 1 học viên', attendance.status === 200 || attendance.status === 201,
    `HTTP ${attendance.status}`);

  const attendanceList = await request('GET', `/diem-danh?buoi_hoc_id=${firstSession && firstSession.id}`, { token: A });
  check('TC30 Đọc lại điểm danh vừa lưu', attendanceList.status === 200 &&
    attendanceList.data.some((r) => r.trang_thai === 'CoMat'),
    `HTTP ${attendanceList.status}, ${attendanceList.data.length} dòng`);

  // 31-33: điểm + báo cáo
  const scoreTypes = await request('GET', `/dau-diem?khoaHoc=${attendClass.khoa_hoc_id}`, { token: A });
  const scoreType = scoreTypes.data && scoreTypes.data[0];
  const score = await request('POST', '/diem', {
    token: A,
    body: {
      hoc_vien_id: firstStudent && firstStudent.hoc_vien_id,
      lop_id: attendClass.id,
      dau_diem_id: scoreType && scoreType.id,
      diem_so: 8.5,
      cong_bo: true
    }
  });
  check('TC31 Nhập điểm và công bố', score.status === 201,
    `HTTP ${score.status}, điểm=${score.data && score.data.diem_so}`);

  const scoreboard = await request('GET', `/diem/lop/${attendClass.id}/bang-diem`, { token: A });
  check('TC32 Bảng điểm lớp có dữ liệu', scoreboard.status === 200,
    `HTTP ${scoreboard.status}`);

  const attendanceReport = await request('GET', '/bao-cao/chuyen-can?tu=2026-01-01&den=2027-12-31', { token: A });
  check('TC33 Báo cáo chuyên cần', attendanceReport.status === 200,
    `HTTP ${attendanceReport.status}, ${Array.isArray(attendanceReport.data) ? attendanceReport.data.length : 0} dòng`);

  const gpaReport = await request('GET', '/bao-cao/diem-trung-binh', { token: A });
  check('TC34 Báo cáo điểm trung bình', gpaReport.status === 200,
    `HTTP ${gpaReport.status}`);

  const revenueReport = await request('GET', '/bao-cao/doanh-thu', { token: A });
  check('TC35 Báo cáo doanh thu', revenueReport.status === 200,
    `HTTP ${revenueReport.status}`);

  // 36-40: luồng client
  const username = 'hocvien_test_' + suffix;
  const register = await request('POST', '/auth/dang-ky', {
    body: {
      ten_dang_nhap: username,
      mat_khau: 'Test@123456',
      ho_ten: 'Học Viên Kiểm Thử ' + suffix,
      email: username + '@example.com',
      so_dien_thoai: '0901234567',
      ngay_sinh: '2004-05-20'
    }
  });
  const newToken = register.data && register.data.token;
  check('TC36 Đăng ký tài khoản học viên mới', register.status === 201 && !!newToken,
    `HTTP ${register.status}`);

  const openClasses = await request('GET', '/client/lop-con-cho', { token: newToken });
  const openClass = openClasses.data && openClasses.data[0];
  check('TC37 Danh sách lớp còn chỗ', openClasses.status === 200 && !!openClass,
    `HTTP ${openClasses.status}, ${openClasses.data && openClasses.data.length} lớp`);

  const clientEnroll = await request('POST', '/client/dang-ky', {
    token: newToken, body: { lop_id: openClass.lop_id }
  });
  const clientEnrollId = clientEnroll.data && clientEnroll.data.id;
  check('TC38 Học viên tự đăng ký lớp', clientEnroll.status === 201,
    `HTTP ${clientEnroll.status}, id=${clientEnrollId}`);

  const clientDup = await request('POST', '/client/dang-ky', {
    token: newToken, body: { lop_id: openClass.lop_id }
  });
  check('TC39 Chặn đăng ký trùng lớp', clientDup.status === 409, `HTTP ${clientDup.status}`);

  const clientCancelRequest = await request('POST', `/client/dang-ky/${clientEnrollId}/yeu-cau-huy`, {
    token: newToken, body: { ly_do: 'Lịch học trùng với thời khóa biểu ở trường nên tôi muốn hủy đăng ký.' }
  });
  check('TC40 Gửi yêu cầu hủy đăng ký kèm lý do (chờ trung tâm duyệt)', clientCancelRequest.status === 201 &&
    clientCancelRequest.data && clientCancelRequest.data.trang_thai === 'ChoDuyet',
    `HTTP ${clientCancelRequest.status}, id=${clientCancelRequest.data && clientCancelRequest.data.id}`);

  const dupAccount = await request('POST', '/auth/dang-ky', {
    body: {
      ten_dang_nhap: username,
      mat_khau: 'Test@123456',
      ho_ten: 'Tài khoản trùng'
    }
  });
  check('TC41 Chặn đăng ký trùng tên đăng nhập', dupAccount.status === 409,
    `HTTP ${dupAccount.status}`);

  const myClasses = await request('GET', '/client/lop-cua-toi', { token: S });
  const paid = myClasses.data && myClasses.data[0];
  const cancelPaid = await request('DELETE', `/client/dang-ky/${paid && paid.ghi_danh_id}`, { token: S });
  check('TC42 Hủy trực tiếp trả 409 — bắt buộc gửi yêu cầu kèm lý do để trung tâm duyệt', cancelPaid.status === 409,
    `HTTP ${cancelPaid.status}, ${cancelPaid.data && cancelPaid.data.message}`);

  const clientDebt = await request('GET', '/client/cong-no', { token: S });
  check('TC43 Client xem công nợ', clientDebt.status === 200, `HTTP ${clientDebt.status}`);

  const clientReceipts = await request('GET', '/client/lich-su-dong-tien', { token: S });
  check('TC44 Client xem lịch sử đóng tiền', clientReceipts.status === 200,
    `HTTP ${clientReceipts.status}, ${clientReceipts.data.length} phiếu`);

  console.log(`\n================ KẾT QUẢ ================`);
  console.log(`Tổng: ${pass + fail} test  |  PASS: ${pass}  |  FAIL: ${fail}`);
  if (fail) {
    console.log('Test lỗi: ' + results.filter((r) => !r.ok).map((r) => r.name).join(', '));
    process.exitCode = 1;
  }
})().catch((err) => {
  console.error('Lỗi chạy test:', err);
  process.exit(1);
});
