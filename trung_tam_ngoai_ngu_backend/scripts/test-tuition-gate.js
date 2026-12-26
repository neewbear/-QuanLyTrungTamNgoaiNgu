/**
 * Kiểm thử quy ước "đóng học phí trước ngày khai giảng mới đủ điều kiện học":
 * - Trước khai giảng: chưa đóng đủ vẫn giữ chỗ (chưa khóa học).
 * - Từ ngày khai giảng: chưa đủ học phí => bi_khoa_hoc_phi = true, du_dieu_kien_hoc = false:
 *   không điểm danh được, không nhập điểm được, tài liệu và bài tập của lớp bị ẩn/không nộp được.
 * - ADMIN thu đủ học phí (POST /phieu-thu) => mở khóa ngay (mọi thứ hoạt động trở lại).
 * Cách chạy (backend đang bật với bản sao dữ liệu mẫu mới):
 *   $env:API_URL="http://127.0.0.1:3000"; node scripts/test-tuition-gate.js
 */
const BASE = process.env.API_URL || 'http://127.0.0.1:3000';

let pass = 0;
let fail = 0;
const failures = [];

function check(name, condition, detail) {
  if (condition) {
    pass++;
    console.log('PASS  ' + name);
  } else {
    fail++;
    failures.push(name);
    console.log('FAIL  ' + name + (detail === undefined ? '' : ' -> ' + JSON.stringify(detail).slice(0, 500)));
  }
}

async function req(method, path, token, body) {
  const res = await fetch(BASE + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: 'Bearer ' + token } : {})
    },
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await res.text();
  let data = null;
  try { data = text ? JSON.parse(text) : null; } catch (_) { data = text; }
  return { status: res.status, data };
}

function futureVn(days) {
  const vn = new Date(Date.now() + 7 * 3600000 + days * 86400000);
  const p = (n) => String(n).padStart(2, '0');
  return `${vn.getUTCFullYear()}-${p(vn.getUTCMonth() + 1)}-${p(vn.getUTCDate())} ${p(vn.getUTCHours())}:${p(vn.getUTCMinutes())}`;
}

function todayVn() {
  return new Date(Date.now() + 7 * 3600000).toISOString().slice(0, 10);
}

(async () => {
  const adminRes = await req('POST', '/auth/dang-nhap', null, { ten_dang_nhap: 'admin', mat_khau: 'Admin@123' });
  const hv001Res = await req('POST', '/auth/dang-nhap', null, { ten_dang_nhap: 'hocvien001', mat_khau: 'HocVien@123' });
  const admin = adminRes.data && adminRes.data.token;
  const hv001 = hv001Res.data && hv001Res.data.token;
  const today = todayVn();

  // ---------- 0. Dữ liệu mẫu: công nợ chỉ nằm ở lớp sắp khai giảng ----------
  const seedDebts = await req('GET', '/cong-no', admin);
  check('seed: /cong-no trả 200 và có khoản nợ mẫu', seedDebts.status === 200 && Array.isArray(seedDebts.data) && seedDebts.data.length >= 1,
    seedDebts.data && seedDebts.data.length);
  check('seed: mọi khoản nợ mẫu đều ở lớp chưa khai giảng nên chưa bị khóa học',
    seedDebts.status === 200 && seedDebts.data.every((d) => d.bi_khoa_hoc_phi === (String(d.han_thanh_toan).slice(0, 10) <= today)
      && d.du_dieu_kien_hoc === !d.bi_khoa_hoc_phi),
    seedDebts.data.map((d) => ({ lop: d.ma_lop, kg: d.han_thanh_toan, khoa: d.bi_khoa_hoc_phi, qua_han: d.qua_han })));

  // ---------- 1. hocvien001: lớp đang học đã đóng đủ, lớp sắp khai giảng chưa khóa ----------
  const my001 = await req('GET', '/client/lop-cua-toi', hv001);
  const eng04 = my001.data && my001.data.find((x) => String(x.ma_lop).startsWith('ENG1-04-'));
  const cn01 = my001.data && my001.data.find((x) => String(x.ma_lop).startsWith('CN1-01-'));
  check('hocvien001: ENG1-04-2026 đã đóng đủ, không bị khóa học',
    eng04 && eng04.da_dong_du === true && eng04.bi_khoa_hoc_phi === false && eng04.du_dieu_kien_hoc === true,
    eng04 && { da_dong_du: eng04.da_dong_du, khoa: eng04.bi_khoa_hoc_phi, du_dk: eng04.du_dieu_kien_hoc });
  const cnExpectedLocked = String(cn01 && cn01.khai_giang).slice(0, 10) <= today;
  check('hocvien001: CN1-01-2026 còn nợ, chỉ bị khóa khi đã tới ngày khai giảng',
    cn01 && cn01.da_dong_du === false && cn01.bi_khoa_hoc_phi === cnExpectedLocked && cn01.du_dieu_kien_hoc === !cnExpectedLocked,
    cn01 && { kg: cn01.khai_giang, khoa: cn01.bi_khoa_hoc_phi, du_dk: cn01.du_dieu_kien_hoc });
  const debt001 = await req('GET', '/client/cong-no', hv001);
  const cnDebt = debt001.data && debt001.data.find((x) => String(x.ma_lop).startsWith('CN1-01-'));
  check('hocvien001: /client/cong-no CN1-01-2026 nhất quán bi_khoa_hoc_phi / qua_han / du_dieu_kien_hoc',
    cnDebt && cnDebt.bi_khoa_hoc_phi === cnExpectedLocked && cnDebt.qua_han === cnExpectedLocked && cnDebt.du_dieu_kien_hoc === !cnExpectedLocked,
    cnDebt && { khoa: cnDebt.bi_khoa_hoc_phi, qua_han: cnDebt.qua_han, du_dk: cnDebt.du_dieu_kien_hoc });
  const tl19 = await req('GET', '/client/tai-lieu?lop_id=19', hv001);
  const bt19 = await req('GET', '/client/bai-tap?lop_id=19', hv001);
  check('hocvien001: lớp đã đóng đủ (ENG1-04-2026) vẫn xem được tài liệu và bài tập',
    tl19.status === 200 && tl19.data.length > 0 && bt19.status === 200 && bt19.data.length > 0,
    { tl: tl19.data && tl19.data.length, bt: bt19.data && bt19.data.length });
  if (!cnExpectedLocked) {
    const cc001 = await req('GET', '/client/chuyen-can?lop=5', hv001);
    const ccCn = cc001.data && cc001.data[0];
    check('hocvien001: lớp chưa khai giảng (CN1-01-2026) chưa bị khóa (bi_khoa_hoc_phi=false)',
      ccCn && ccCn.bi_khoa_hoc_phi === false && ccCn.du_dieu_kien_hoc === true, ccCn);
  }

  // ---------- 2. Tạo học viên mới, ghi danh vào lớp ĐANG HỌC nhưng chưa đóng học phí ----------
  const classes = (await req('GET', '/lop-hoc', admin)).data || [];
  const activeClasses = classes
    .filter((c) => c.trang_thai === 'DANG_HOC' && String(c.khai_giang).slice(0, 10) <= today && c.so_hoc_vien < c.si_so_toi_da)
    .sort((a, b) => String(a.khai_giang).localeCompare(String(b.khai_giang)));
  let cls = null;
  let finishedSession = null;
  for (const c of activeClasses) {
    const ss = (await req('GET', `/buoi-hoc?lop=${c.id}`, admin)).data || [];
    const s = ss.find((x) => x.da_ket_thuc === true && x.trang_thai !== 'Huy');
    if (s) { cls = c; finishedSession = s; break; }
  }
  check('tìm được lớp đang học còn chỗ và có buổi đã kết thúc để kiểm thử', !!cls && !!finishedSession, cls && cls.ma_lop);

  const suffix = Date.now();
  const username = 'hvgate' + suffix;
  const reg = await req('POST', '/auth/dang-ky', null, {
    ten_dang_nhap: username,
    mat_khau: 'Test@123456',
    ho_ten: 'Học Viên Kiểm Thử Học Phí',
    email: `${username}@test.local`
  });
  const newHvId = reg.data && reg.data.user && reg.data.user.hoc_vien_id;
  const newToken = reg.data && reg.data.token;
  check('đăng ký tài khoản học viên mới để kiểm thử (201)', reg.status === 201 && !!newHvId && !!newToken, reg.data);

  const mat = await req('POST', '/tai-lieu', admin, {
    lop_id: cls.id, tieu_de: 'Tài liệu kiểm thử mở khóa học phí', mo_ta: 'Dùng kiểm thử quy ước học phí', loai: 'PDF'
  });
  const asg = await req('POST', '/bai-tap', admin, {
    lop_id: cls.id, tieu_de: 'Bài tập kiểm thử mở khóa học phí', mo_ta: 'Dùng kiểm thử quy ước học phí',
    loai: 'BAI_TAP', han_nop: futureVn(3), diem_toi_da: 10, trang_thai: 'DangMo'
  });
  check('tạo tài liệu + bài tập kiểm thử cho lớp đang học (201)', mat.status === 201 && asg.status === 201,
    { mat: mat.status, asg: asg.status, detail: mat.data || asg.data });

  const enroll = await req('POST', '/hoc-vien/ghi-danh', admin, { hoc_vien_id: newHvId, lop_id: cls.id });
  check('ADMIN ghi danh học viên mới vào lớp đang học (chưa đóng học phí) -> 201', enroll.status === 201, enroll.data);

  const studentsBefore = await req('GET', `/lop-hoc/${cls.id}/hoc-vien`, admin);
  const stBefore = studentsBefore.data && studentsBefore.data.find((x) => x.hoc_vien_id === newHvId);
  const hocPhi = stBefore ? Number(stBefore.hoc_phi) : 0;
  check('học viên mới trong lớp đang học bị đánh dấu bi_khoa_hoc_phi=true, du_dieu_kien_hoc=false, còn nợ đủ học phí',
    stBefore && stBefore.bi_khoa_hoc_phi === true && stBefore.du_dieu_kien_hoc === false
      && stBefore.da_dong_du === false && Number(stBefore.con_no) === hocPhi && hocPhi > 0,
    stBefore && { khoa: stBefore.bi_khoa_hoc_phi, du_dk: stBefore.du_dieu_kien_hoc, con_no: stBefore.con_no, hoc_phi: stBefore.hoc_phi });
  check('các học viên khác của lớp (đã đóng đủ) không bị khóa',
    studentsBefore.data && studentsBefore.data.filter((x) => x.hoc_vien_id !== newHvId).every((x) => x.bi_khoa_hoc_phi === false && x.du_dieu_kien_hoc === true));

  const debtRow = await req('GET', `/cong-no?lop=${cls.id}`, admin);
  const debtBefore = debtRow.data && debtRow.data.find((x) => x.hoc_vien_id === newHvId);
  check('ADMIN /cong-no gắn nhãn bi_khoa_hoc_phi=true, qua_han=true cho khoản nợ lớp đã khai giảng',
    debtBefore && debtBefore.bi_khoa_hoc_phi === true && debtBefore.du_dieu_kien_hoc === false
      && debtBefore.qua_han === true && Number(debtBefore.con_no) === hocPhi,
    debtBefore);

  // ---------- 3. Phía học viên khi chưa đủ điều kiện học ----------
  const myBefore = await req('GET', '/client/lop-cua-toi', newToken);
  const myClsBefore = myBefore.data && myBefore.data.find((x) => x.lop_id === cls.id);
  check('/client/lop-cua-toi: lớp bị khóa học (bi_khoa_hoc_phi=true, du_dieu_kien_hoc=false)',
    myClsBefore && myClsBefore.bi_khoa_hoc_phi === true && myClsBefore.du_dieu_kien_hoc === false
      && myClsBefore.da_dong_du === false && Number(myClsBefore.con_no) === hocPhi,
    myClsBefore);

  const tqBefore = await req('GET', '/client/tong-quan', newToken);
  check('/client/tong-quan: đếm so_lop_cho_hoc_phi=1, ẩn bài tập lớp bị khóa khỏi thống kê',
    tqBefore.status === 200 && tqBefore.data.thong_ke.so_lop_cho_hoc_phi === 1
      && tqBefore.data.lop_dang_hoc.length === 1 && tqBefore.data.lop_dang_hoc[0].bi_khoa_hoc_phi === true
      && tqBefore.data.thong_ke.bai_tap_mo === 0 && tqBefore.data.bai_tap_sap_het_han.length === 0,
    tqBefore.data && { tk: tqBefore.data.thong_ke, lop: tqBefore.data.lop_dang_hoc && tqBefore.data.lop_dang_hoc.length });

  const tlBefore = await req('GET', `/client/tai-lieu?lop_id=${cls.id}`, newToken);
  const btBefore = await req('GET', `/client/bai-tap?lop_id=${cls.id}`, newToken);
  check('/client/tai-lieu và /client/bai-tap: ẩn tài liệu & bài tập của lớp bị khóa',
    tlBefore.status === 200 && tlBefore.data.length === 0 && btBefore.status === 200 && btBefore.data.length === 0,
    { tl: tlBefore.data, bt: btBefore.data && btBefore.data.length });

  const btDetailBefore = await req('GET', `/client/bai-tap/${asg.data.id}`, newToken);
  check('/client/bai-tap/:id lớp bị khóa -> 409 kèm hướng dẫn hoàn tất học phí',
    btDetailBefore.status === 409 && btDetailBefore.data.bi_khoa_hoc_phi === true
      && /hoàn tất học phí/i.test(btDetailBefore.data.message || ''),
    btDetailBefore.data);

  const submitBefore = await req('POST', `/client/bai-tap/${asg.data.id}/nop`, newToken, {
    noi_dung: 'Em nộp bài khi chưa hoàn tất học phí (phải bị chặn).'
  });
  check('/client/bai-tap/:id/nop lớp bị khóa -> 409 (chưa đủ điều kiện nộp bài)',
    submitBefore.status === 409 && submitBefore.data.bi_khoa_hoc_phi === true
      && /hoàn tất học phí/i.test(submitBefore.data.message || ''),
    submitBefore.data);

  const lopBefore = await req('GET', `/client/lop/${cls.id}`, newToken);
  check('/client/lop/:id lớp bị khóa: ẩn tài liệu & bài tập nhưng vẫn xem được lịch học',
    lopBefore.status === 200 && lopBefore.data.lop.bi_khoa_hoc_phi === true
      && lopBefore.data.tai_lieu.length === 0 && lopBefore.data.bai_tap.length === 0
      && lopBefore.data.lich_hoc.length >= 1,
    lopBefore.data && { lop: lopBefore.data.lop.bi_khoa_hoc_phi, tl: lopBefore.data.tai_lieu.length, bt: lopBefore.data.bai_tap.length });

  const ccBefore = await req('GET', `/client/chuyen-can?lop=${cls.id}`, newToken);
  const ccRowBefore = ccBefore.data && ccBefore.data[0];
  check('/client/chuyen-can: lớp bị khóa có bi_khoa_hoc_phi=true, du_dieu_kien_hoc=false',
    ccRowBefore && ccRowBefore.bi_khoa_hoc_phi === true && ccRowBefore.du_dieu_kien_hoc === false, ccRowBefore);

  const lichBefore = await req('GET', '/client/lich-tuan', newToken);
  check('/client/lich-tuan: học viên vẫn xem được lịch lớp dù đang bị khóa học phí',
    lichBefore.status === 200 && lichBefore.data.lich_tuan.some((x) => x.lop_id === cls.id));

  // ---------- 4. Điểm danh & nhập điểm bị chặn khi chưa đủ điều kiện học ----------
  const attBefore = await req('POST', '/diem-danh', admin, {
    buoi_hoc_id: finishedSession.id,
    danh_sach: [{ hoc_vien_id: newHvId, trang_thai: 'CoMat', ghi_chu: 'Kiểm thử chưa đóng học phí' }]
  });
  check('POST /diem-danh học viên chưa hoàn tất học phí -> 409 (chưa đủ điều kiện điểm danh)',
    attBefore.status === 409 && attBefore.data.bi_khoa_hoc_phi === true
      && /chưa hoàn tất học phí/i.test(attBefore.data.message || ''),
    attBefore.data);

  const gradeSheetBefore = await req('GET', `/diem/lop/${cls.id}/bang-diem`, admin);
  const newHvSheet = gradeSheetBefore.data && gradeSheetBefore.data.find((r) => r.hoc_vien_id === newHvId);
  check('GET /diem/lop/:id/bang-diem gắn cờ bi_khoa_hoc_phi cho học viên chưa đủ điều kiện',
    newHvSheet && newHvSheet.bi_khoa_hoc_phi === true && newHvSheet.du_dieu_kien_hoc === false
      && Number(newHvSheet.con_no) === hocPhi && Number(newHvSheet.hoc_phi) === hocPhi,
    newHvSheet);
  check('GET /diem/lop/:id/bang-diem không gắn cờ khóa cho học viên đã đóng đủ',
    gradeSheetBefore.data && gradeSheetBefore.data.filter((r) => r.hoc_vien_id !== newHvId).every((r) => r.bi_khoa_hoc_phi === false));

  const dauDiem = (await req('GET', `/dau-diem?khoaHoc=${cls.khoa_hoc_id}`, admin)).data || [];
  const dd = dauDiem.find((x) => x.ten !== 'Cuối kỳ') || dauDiem[0];
  const scoreBefore = await req('POST', '/diem', admin, {
    hoc_vien_id: newHvId, lop_id: cls.id, dau_diem_id: dd && dd.id, diem_so: 7, cong_bo: false
  });
  check('POST /diem học viên chưa hoàn tất học phí -> 409 (chưa đủ điều kiện nhập điểm)',
    scoreBefore.status === 409 && scoreBefore.data.bi_khoa_hoc_phi === true
      && /chưa hoàn tất học phí/i.test(scoreBefore.data.message || ''),
    scoreBefore.data);

  // ---------- 5. Thu một phần vẫn khóa, thu đủ mở khóa ngay ----------
  const partialAmount = Math.min(500000, Math.max(1, Math.floor(hocPhi / 2)));
  const pay1 = await req('POST', '/phieu-thu', admin, {
    ghi_danh_id: enroll.data.id, so_tien: partialAmount, hinh_thuc: 'TIEN_MAT'
  });
  check('thu một phần: phiếu thu 201, da_dong_du=false, vẫn bi_khoa_hoc_phi=true',
    pay1.status === 201 && pay1.data.da_dong_du === false && pay1.data.bi_khoa_hoc_phi === true
      && pay1.data.du_dieu_kien_hoc === false && Number(pay1.data.da_dong) === partialAmount
      && Number(pay1.data.con_no) === hocPhi - partialAmount,
    pay1.data);

  const tlPartial = await req('GET', `/client/tai-lieu?lop_id=${cls.id}`, newToken);
  const btDetailPartial = await req('GET', `/client/bai-tap/${asg.data.id}`, newToken);
  check('thu một phần vẫn đang bị khóa học (tài liệu vẫn ẩn, bài tập vẫn 409)',
    tlPartial.data && tlPartial.data.length === 0 && btDetailPartial.status === 409,
    { tl: tlPartial.data && tlPartial.data.length, bt: btDetailPartial.status });

  const pay2 = await req('POST', '/phieu-thu', admin, {
    ghi_danh_id: enroll.data.id, so_tien: Number(pay1.data.con_no), hinh_thuc: 'CHUYEN_KHOAN'
  });
  check('thu đủ học phí: 201, da_dong_du=true, bi_khoa_hoc_phi=false, du_dieu_kien_hoc=true, báo mở khóa',
    pay2.status === 201 && pay2.data.da_dong_du === true && pay2.data.bi_khoa_hoc_phi === false
      && pay2.data.du_dieu_kien_hoc === true && Number(pay2.data.con_no) === 0
      && Number(pay2.data.da_dong) === hocPhi && /mở khóa/i.test(pay2.data.message || ''),
    pay2.data);

  // ---------- 6. Sau khi thu đủ: mọi thứ mở khóa ngay ----------
  const studentsAfter = await req('GET', `/lop-hoc/${cls.id}/hoc-vien`, admin);
  const stAfter = studentsAfter.data && studentsAfter.data.find((x) => x.hoc_vien_id === newHvId);
  check('sau thu đủ: /lop-hoc/:id/hoc-vien chuyển bi_khoa_hoc_phi=false, du_dieu_kien_hoc=true, da_dong_du=true',
    stAfter && stAfter.bi_khoa_hoc_phi === false && stAfter.du_dieu_kien_hoc === true
      && stAfter.da_dong_du === true && Number(stAfter.con_no) === 0,
    stAfter);

  const myAfter = await req('GET', '/client/lop-cua-toi', newToken);
  const myClsAfter = myAfter.data && myAfter.data.find((x) => x.lop_id === cls.id);
  check('sau thu đủ: /client/lop-cua-toi chuyển bi_khoa_hoc_phi=false, du_dieu_kien_hoc=true, da_dong_du=true',
    myClsAfter && myClsAfter.bi_khoa_hoc_phi === false && myClsAfter.du_dieu_kien_hoc === true
      && myClsAfter.da_dong_du === true,
    myClsAfter);

  const tlAfter = await req('GET', `/client/tai-lieu?lop_id=${cls.id}`, newToken);
  const btAfter = await req('GET', `/client/bai-tap?lop_id=${cls.id}`, newToken);
  check('sau thu đủ: học viên thấy lại tài liệu & bài tập của lớp',
    tlAfter.status === 200 && tlAfter.data.some((x) => x.id === mat.data.id)
      && btAfter.status === 200 && btAfter.data.some((x) => x.id === asg.data.id),
    { tl: tlAfter.data && tlAfter.data.length, bt: btAfter.data && btAfter.data.length });

  const btDetailAfter = await req('GET', `/client/bai-tap/${asg.data.id}`, newToken);
  const lopAfter = await req('GET', `/client/lop/${cls.id}`, newToken);
  check('sau thu đủ: /client/bai-tap/:id và /client/lop/:id mở lại bình thường',
    btDetailAfter.status === 200 && btDetailAfter.data.id === asg.data.id
      && lopAfter.status === 200 && lopAfter.data.lop.bi_khoa_hoc_phi === false
      && lopAfter.data.tai_lieu.length > 0 && lopAfter.data.bai_tap.length > 0,
    { bt: btDetailAfter.status, lop: lopAfter.data && lopAfter.data.lop.bi_khoa_hoc_phi });

  const tqAfter = await req('GET', '/client/tong-quan', newToken);
  check('sau thu đủ: /client/tong-quan so_lop_cho_hoc_phi=0, có bài tập đang mở',
    tqAfter.status === 200 && tqAfter.data.thong_ke.so_lop_cho_hoc_phi === 0
      && tqAfter.data.thong_ke.bai_tap_mo >= 1 && tqAfter.data.bai_tap_sap_het_han.some((x) => x.id === asg.data.id),
    tqAfter.data && tqAfter.data.thong_ke);

  const ccAfter = await req('GET', `/client/chuyen-can?lop=${cls.id}`, newToken);
  const ccRowAfter = ccAfter.data && ccAfter.data[0];
  check('sau thu đủ: /client/chuyen-can chuyển bi_khoa_hoc_phi=false',
    ccRowAfter && ccRowAfter.bi_khoa_hoc_phi === false && ccRowAfter.du_dieu_kien_hoc === true, ccRowAfter);

  const submitAfter = await req('POST', `/client/bai-tap/${asg.data.id}/nop`, newToken, {
    noi_dung: 'Em đã hoàn tất học phí và nộp bài tập kiểm thử đầy đủ theo yêu cầu.'
  });
  check('sau thu đủ: học viên nộp bài tập được (201)', submitAfter.status === 201, submitAfter.data);

  const attAfter = await req('POST', '/diem-danh', admin, {
    buoi_hoc_id: finishedSession.id,
    danh_sach: [{ hoc_vien_id: newHvId, trang_thai: 'CoMat', ghi_chu: 'Đã hoàn tất học phí' }]
  });
  check('sau thu đủ: ADMIN điểm danh được học viên (200)', attAfter.status === 200, attAfter.data);

  const scoreAfter = await req('POST', '/diem', admin, {
    hoc_vien_id: newHvId, lop_id: cls.id, dau_diem_id: dd && dd.id, diem_so: 7, cong_bo: false
  });
  check('sau thu đủ: ADMIN nhập điểm được cho học viên (201)', scoreAfter.status === 201, scoreAfter.data);

  console.log(`\nKết quả: ${pass} PASS / ${fail} FAIL`);
  if (fail) {
    console.log('Các test lỗi: ' + failures.join(' | '));
    process.exit(1);
  }
})().catch((err) => {
  console.error('Lỗi chạy test:', err);
  process.exit(1);
});
