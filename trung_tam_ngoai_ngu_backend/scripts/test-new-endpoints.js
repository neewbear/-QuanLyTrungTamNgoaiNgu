/**
 * Kiểm thử nhanh các endpoint mới/sửa đổi (chạy với backend thật + PGlite cục bộ).
 * Cách chạy: node scripts/test-new-endpoints.js
 */
const BASE = process.env.API_URL || 'http://127.0.0.1:3000';

let pass = 0;
let fail = 0;
const failures = [];

function check(name, condition, detail = '') {
  if (condition) {
    pass++;
    console.log(`PASS  ${name}`);
  } else {
    fail++;
    failures.push(name);
    console.log(`FAIL  ${name}${detail ? ' -> ' + detail : ''}`);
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

async function login(username, password) {
  return request('POST', '/auth/dang-nhap', {
    body: { ten_dang_nhap: username, mat_khau: password }
  });
}

(async () => {
  const health = await request('GET', '/health');
  check('GET /health trả 200', health.status === 200, `status=${health.status}`);

  const admin = await login('admin', 'Admin@123');
  check('Đăng nhập ADMIN', admin.status === 200 && admin.data.user.vai_tro === 'ADMIN',
    `status=${admin.status}`);

  const teacher = await login('giaovien01', 'GiaoVien@123');
  check('Đăng nhập GIÁO VIÊN', teacher.status === 200 && teacher.data.user.vai_tro === 'GIAO_VIEN',
    `status=${teacher.status}`);

  const student = await login('hocvien001', 'HocVien@123');
  check('Đăng nhập HỌC VIÊN', student.status === 200 && student.data.user.vai_tro === 'HOC_VIEN',
    `status=${student.status}`);

  const parent = await login('phuhuynh1', 'PhuHuynh@123');
  check('Đăng nhập PHỤ HUYNH', parent.status === 200 && parent.data.user.vai_tro === 'PHU_HUYNH',
    `status=${parent.status}`);

  const adminToken = admin.data.token;
  const teacherToken = teacher.data.token;
  const studentToken = student.data.token;

  const teacherDashboard = await request('GET', '/dashboard', { token: teacherToken });
  check('Dashboard cho GIÁO VIÊN trả 200', teacherDashboard.status === 200,
    `status=${teacherDashboard.status}`);

  const studentDashboard = await request('GET', '/dashboard', { token: studentToken });
  check('HỌC VIÊN gọi /dashboard bị chặn 403', studentDashboard.status === 403,
    `status=${studentDashboard.status}`);

  const teacherStudents = await request('GET', '/hoc-vien', { token: teacherToken });
  check('GIÁO VIÊN xem được học viên lớp mình', teacherStudents.status === 200,
    `status=${teacherStudents.status} count=${Array.isArray(teacherStudents.data) ? teacherStudents.data.length : '?'}`);

  const attendance = await request('GET', '/hoc-vien/83/chuyen-can', { token: adminToken });
  check('GET /hoc-vien/:id/chuyen-can trả 200', attendance.status === 200,
    `status=${attendance.status}`);

  const scoreboard = await request('GET', '/hoc-vien/83/bang-diem', { token: adminToken });
  check('GET /hoc-vien/:id/bang-diem trả 200', scoreboard.status === 200,
    `status=${scoreboard.status}`);

  const username = 'hocvien_test_' + Date.now();
  const register = await request('POST', '/auth/dang-ky', {
    body: {
      ten_dang_nhap: username,
      mat_khau: 'Test@123456',
      ho_ten: 'Học Viên Kiểm Thử',
      email: username + '@example.com',
      so_dien_thoai: '0901234567',
      ngay_sinh: '2004-05-20'
    }
  });
  check('POST /auth/dang-ky tạo tài khoản mới', register.status === 201,
    `status=${register.status} message=${register.data && register.data.message}`);
  const newToken = register.data && register.data.token;

  const openClasses = await request('GET', '/client/lop-con-cho', { token: newToken });
  check('GET /client/lop-con-cho trả 200', openClasses.status === 200,
    `status=${openClasses.status}`);
  const target = Array.isArray(openClasses.data) && openClasses.data.length
    ? openClasses.data[0] : null;
  check('Có ít nhất một lớp còn chỗ', !!target);

  let enrollmentId = null;
  if (target) {
    const enroll = await request('POST', '/client/dang-ky', {
      token: newToken,
      body: { lop_id: target.lop_id }
    });
    enrollmentId = enroll.data && enroll.data.id;
    check('HỌC VIÊN đăng ký lớp còn chỗ', enroll.status === 201,
      `status=${enroll.status} message=${enroll.data && enroll.data.message}`);

    const duplicate = await request('POST', '/client/dang-ky', {
      token: newToken,
      body: { lop_id: target.lop_id }
    });
    check('Chặn đăng ký trùng lớp (409)', duplicate.status === 409,
      `status=${duplicate.status}`);

    if (enrollmentId) {
      const cancel = await request('POST', '/client/dang-ky/' + enrollmentId + '/yeu-cau-huy', {
        token: newToken,
        body: { ly_do: 'Lịch học trùng với thời khóa biểu ở trường nên tôi muốn hủy đăng ký lớp này.' }
      });
      check('Gửi yêu cầu hủy đăng ký kèm lý do (chờ duyệt)', cancel.status === 201 && cancel.data && cancel.data.trang_thai === 'ChoDuyet',
        `status=${cancel.status} message=${cancel.data && cancel.data.message}`);
    }
  }

  // Tài khoản demo hocvien001 đã có phiếu thu -> không được hủy đăng ký.
  const myClasses = await request('GET', '/client/lop-cua-toi', { token: studentToken });
  check('GET /client/lop-cua-toi trả 200', myClasses.status === 200,
    `status=${myClasses.status}`);
  const paidEnrollment = Array.isArray(myClasses.data) ? myClasses.data[0] : null;
  if (paidEnrollment) {
    const cancelPaid = await request('DELETE', '/client/dang-ky/' + paidEnrollment.ghi_danh_id, {
      token: studentToken
    });
    check('Không hủy trực tiếp được (409) — phải gửi yêu cầu kèm lý do để trung tâm duyệt', cancelPaid.status === 409,
      `status=${cancelPaid.status} message=${cancelPaid.data && cancelPaid.data.message}`);
  }

  const receipts = await request('GET', '/client/lich-su-dong-tien', { token: studentToken });
  check('GET /client/lich-su-dong-tien trả 200', receipts.status === 200,
    `status=${receipts.status}`);

  const debts = await request('GET', '/client/cong-no', { token: studentToken });
  check('GET /client/cong-no trả 200', debts.status === 200,
    `status=${debts.status}`);

  console.log(`\nKết quả: ${pass} PASS / ${fail} FAIL`);
  if (fail) {
    console.log('Các test lỗi: ' + failures.join(', '));
    process.exit(1);
  }
})().catch((err) => {
  console.error('Lỗi chạy test:', err);
  process.exit(1);
});
