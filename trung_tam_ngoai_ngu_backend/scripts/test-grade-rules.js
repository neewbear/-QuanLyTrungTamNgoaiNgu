/**
 * Kiểm thử quy tắc thời điểm nhập điểm (khớp seed.sql / check-seed):
 * - Lớp SAP_KHAI_GIANG / HUY: chưa thể nhập/công bố điểm (409).
 * - Lớp DANG_HOC chưa qua buổi 10 + 3 ngày: chưa nhập được Chuyên cần / Giữa kỳ / Cuối kỳ (409).
 * - Lớp DANG_HOC đã qua buổi 10 + 3 ngày: nhập được Chuyên cần (201) nhưng Cuối kỳ vẫn chờ lớp kết thúc (409).
 * - Lớp DA_KET_THUC: nhập được Cuối kỳ (201).
 * Cách chạy (backend đang bật với bản sao dữ liệu mẫu mới):
 *   $env:API_URL="http://127.0.0.1:3000"; node scripts/test-grade-rules.js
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

function vnToday() {
  return new Date(Date.now() + 7 * 3600 * 1000).toISOString().slice(0, 10);
}

function addDays(dateText, days) {
  const d = new Date(dateText + 'T00:00:00Z');
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

(async () => {
  const login = await req('POST', '/auth/dang-nhap', null, { ten_dang_nhap: 'admin', mat_khau: 'Admin@123' });
  const admin = login.data && login.data.token;
  if (!admin) throw new Error('Không đăng nhập được admin: ' + JSON.stringify(login.data));

  const today = vnToday();
  const classes = (await req('GET', '/lop-hoc', admin)).data || [];

  async function sessionsOf(cls) {
    return (await req('GET', `/buoi-hoc?lop=${cls.id}`, admin)).data || [];
  }
  function midtermOpenDate(sessions) {
    const s10 = sessions.find((s) => s.so_thu_tu === 10 && s.trang_thai !== 'Huy' && s.ngay);
    return s10 ? addDays(String(s10.ngay).slice(0, 10), 3) : null;
  }
  async function firstEligibleStudent(cls) {
    const rows = (await req('GET', `/lop-hoc/${cls.id}/hoc-vien`, admin)).data || [];
    return rows.find((x) => x.bi_khoa_hoc_phi !== true) || null;
  }

  let sap = null, early = null, activeReady = null, ended = null;
  let sapStudent = null, earlyStudent = null, activeStudent = null, endedStudent = null;
  for (const cls of classes) {
    if (!sap && cls.trang_thai === 'SAP_KHAI_GIANG' && cls.so_hoc_vien > 0) {
      const st = await firstEligibleStudent(cls);
      if (st) { sap = cls; sapStudent = st; }
    }
    if (cls.trang_thai === 'DANG_HOC') {
      const sessions = await sessionsOf(cls);
      const openDate = midtermOpenDate(sessions);
      const lastSession = sessions.filter((s) => s.trang_thai !== 'Huy' && s.ngay)
        .map((s) => String(s.ngay).slice(0, 10)).sort().pop();
      const endedByDate = !lastSession || lastSession <= today;
      if (!early && openDate && openDate > today && !endedByDate) {
        const st = await firstEligibleStudent(cls);
        if (st) { early = cls; earlyStudent = st; }
      }
      if (!activeReady && openDate && openDate <= today && !endedByDate) {
        const st = await firstEligibleStudent(cls);
        if (st) { activeReady = cls; activeStudent = st; }
      }
    }
    if (!ended && cls.trang_thai === 'DA_KET_THUC') {
      const st = await firstEligibleStudent(cls);
      if (st) { ended = cls; endedStudent = st; }
    }
  }

  check('tìm đủ lớp mẫu: sắp khai giảng, đang học chưa mở điểm, đang học đã mở, đã kết thúc',
    !!(sap && early && activeReady && ended),
    { sap: sap && sap.ma_lop, early: early && early.ma_lop, activeReady: activeReady && activeReady.ma_lop, ended: ended && ended.ma_lop });
  if (!sap || !early || !activeReady || !ended) {
    throw new Error('Thiếu lớp mẫu phù hợp để kiểm thử');
  }

  async function assessment(cls, name) {
    const dd = (await req('GET', `/dau-diem?khoaHoc=${cls.khoa_hoc_id}`, admin)).data || [];
    return dd.find((x) => x.ten === name);
  }
  async function postScore(cls, student, name, score = 8) {
    const dd = await assessment(cls, name);
    if (!dd) throw new Error(`Không có đầu điểm "${name}" cho lớp ${cls.ma_lop}`);
    return req('POST', '/diem', admin, {
      hoc_vien_id: student.hoc_vien_id, lop_id: cls.id, dau_diem_id: dd.id, diem_so: score, cong_bo: false
    });
  }

  // 1. Lớp sắp khai giảng: chặn nhập và công bố điểm.
  const sapDd = await assessment(sap, 'Chuyên cần');
  const sapPost = await postScore(sap, sapStudent, 'Chuyên cần');
  check('lớp sắp khai giảng: POST /diem Chuyên cần -> 409 chưa khai giảng',
    sapPost.status === 409 && /chưa khai giảng/i.test(sapPost.data && sapPost.data.message), sapPost);
  const sapPublish = await req('PATCH', '/diem/cong-bo', admin, { lop_id: sap.id, dau_diem_id: sapDd && sapDd.id });
  check('lớp sắp khai giảng: PATCH /diem/cong-bo -> 409',
    sapPublish.status === 409 && /chưa khai giảng/i.test(sapPublish.data && sapPublish.data.message), sapPublish);

  // 2. Lớp đang học chưa qua buổi 10 + 3 ngày: chặn cả 3 đầu điểm.
  for (const name of ['Chuyên cần', 'Giữa kỳ', 'Cuối kỳ']) {
    const r = await postScore(early, earlyStudent, name);
    check(`lớp đang học chưa qua buổi 10 + 3 ngày: POST /diem ${name} -> 409`, r.status === 409, r);
  }

  // 3. Lớp đang học đã qua buổi 10 + 3 ngày: Chuyên cần được phép, Cuối kỳ vẫn chờ kết thúc.
  const midOk = await postScore(activeReady, activeStudent, 'Chuyên cần');
  check('lớp đang học đã qua buổi 10 + 3 ngày: POST /diem Chuyên cần -> 201', midOk.status === 201, midOk);
  const finalEarly = await postScore(activeReady, activeStudent, 'Cuối kỳ');
  check('lớp đang học chưa kết thúc: POST /diem Cuối kỳ -> 409',
    finalEarly.status === 409 && /chưa kết thúc/i.test(finalEarly.data && finalEarly.data.message), finalEarly);

  // 4. Lớp đã kết thúc: Cuối kỳ được phép.
  const finalEnded = await postScore(ended, endedStudent, 'Cuối kỳ', 9);
  check('lớp đã kết thúc: POST /diem Cuối kỳ -> 201', finalEnded.status === 201, finalEnded);

  console.log(`\nKết quả: ${pass} PASS / ${fail} FAIL`);
  if (fail) {
    console.log('Các test lỗi: ' + failures.join(' | '));
    process.exit(1);
  }
})().catch((err) => {
  console.error('Lỗi chạy test:', err);
  process.exit(1);
});
