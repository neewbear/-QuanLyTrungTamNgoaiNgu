/**
 * Bo test dang nhap va phan quyen cho backend.
 *
 * Yeu cau: API dang chay (mac dinh http://localhost:3000).
 * Chay:
 *   node scripts/test-auth.js
 *   $env:API_BASE_URL="https://ten-service.onrender.com"; node scripts/test-auth.js
 *
 * Luu y: moi lan chay chi gui 1 lan sai mat khau cua admin. Gioi han dang
 * nhap sai mac dinh la 10 lan / 15 phut, nen khong nen chay lien tuc qua
 * nhieu lan tren cung mot server ma khong khoi dong lai.
 */
const BASE_URL = process.env.API_BASE_URL || 'http://localhost:3000';

const results = [];

function check(name, condition, detail) {
  results.push({ name, ok: Boolean(condition), detail });
  console.log(`${condition ? 'PASS' : 'FAIL'}  ${name}${detail ? ' - ' + detail : ''}`);
}

async function request(method, path, { token, body } = {}) {
  const headers = {};
  if (body) headers['Content-Type'] = 'application/json';
  if (token) headers.Authorization = `Bearer ${token}`;

  const res = await fetch(`${BASE_URL}${path}`, {
    method,
    headers,
    body: body ? JSON.stringify(body) : undefined
  });

  let data = null;
  try {
    data = await res.json();
  } catch {
    // mot so route co the tra ve body rong
  }
  return { status: res.status, data };
}

async function main() {
  console.log(`=== Test dang nhap va phan quyen (${BASE_URL}) ===\n`);

  // 1. Dang nhap dung
  const adminLogin = await request('POST', '/auth/dang-nhap', {
    body: { ten_dang_nhap: 'admin', mat_khau: 'Admin@123' }
  });
  check('Dang nhap admin dung mat khau', adminLogin.status === 200 && adminLogin.data?.token,
    `status=${adminLogin.status}`);
  const adminToken = adminLogin.data?.token;
  check('Tai khoan admin co vai tro ADMIN', adminLogin.data?.user?.vai_tro === 'ADMIN',
    `vai_tro=${adminLogin.data?.user?.vai_tro}`);

  // 2. Dang nhap sai mat khau
  const wrongPassword = await request('POST', '/auth/dang-nhap', {
    body: { ten_dang_nhap: 'admin', mat_khau: 'sai-mat-khau-123' }
  });
  check('Sai mat khau tra ve 401', wrongPassword.status === 401,
    `status=${wrongPassword.status}`);
  check('Sai mat khau khong tra token', !wrongPassword.data?.token);

  // 3. Tai khoan khong ton tai
  const noUser = await request('POST', '/auth/dang-nhap', {
    body: { ten_dang_nhap: 'khong_ton_tai_9999', mat_khau: 'BatKy@123' }
  });
  check('Tai khoan khong ton tai tra ve 401', noUser.status === 401,
    `status=${noUser.status}`);

  // 4. /auth/me voi token hop le
  const me = await request('GET', '/auth/me', { token: adminToken });
  check('GET /auth/me voi token hop le', me.status === 200 && me.data?.ten_dang_nhap === 'admin',
    `status=${me.status}`);
  check('GET /auth/me khong lo mat khau', me.data && !('mat_khau' in me.data));

  // 5. /auth/me khong co token
  const noToken = await request('GET', '/auth/me');
  check('GET /auth/me thieu token tra ve 401', noToken.status === 401,
    `status=${noToken.status}`);

  // 6. Token sai chu ky
  const badToken = await request('GET', '/auth/me', {
    token: 'abc.def.ghi'
  });
  check('Token khong hop le tra ve 401', badToken.status === 401,
    `status=${badToken.status}`);

  // 7. Hoc vien dang nhap
  const studentLogin = await request('POST', '/auth/dang-nhap', {
    body: { ten_dang_nhap: 'hocvien001', mat_khau: 'HocVien@123' }
  });
  check('Dang nhap hoc vien', studentLogin.status === 200 && studentLogin.data?.token,
    `status=${studentLogin.status}`);
  check('Tai khoan hoc vien co vai tro HOC_VIEN',
    studentLogin.data?.user?.vai_tro === 'HOC_VIEN',
    `vai_tro=${studentLogin.data?.user?.vai_tro}`);
  const studentToken = studentLogin.data?.token;

  // 8. Hoc vien goi API cua admin -> 403
  const studentDashboard = await request('GET', '/dashboard', { token: studentToken });
  check('Hoc vien goi /dashboard bi chan 403', studentDashboard.status === 403,
    `status=${studentDashboard.status}`);

  // 9. Admin goi /dashboard -> 200
  const adminDashboard = await request('GET', '/dashboard', { token: adminToken });
  check('Admin goi /dashboard thanh cong', adminDashboard.status === 200,
    `status=${adminDashboard.status}`);
  check('Dashboard co so hoc vien', adminDashboard.data?.tong_hoc_vien === 250,
    `tong_hoc_vien=${adminDashboard.data?.tong_hoc_vien}`);

  const failed = results.filter((r) => !r.ok).length;
  console.log(`\n=== Ket qua: ${results.length - failed}/${results.length} dat ===`);
  if (failed) {
    console.error(`${failed} test that bai.`);
    process.exit(1);
  }
  console.log('Tat ca test dang nhap va phan quyen deu dat.');
}

main().catch((err) => {
  console.error('Khong chay duoc test:', err.message);
  process.exit(1);
});
