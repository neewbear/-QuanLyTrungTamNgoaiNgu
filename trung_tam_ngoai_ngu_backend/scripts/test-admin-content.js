/**
 * Kiểm thử API quản trị nội dung lớp: thông báo lớp, hỗ trợ học viên, tài liệu lớp,
 * bài tập + chấm bài, tin tức (CRUD, validation, phân quyền ADMIN / GIAO_VIEN / HOC_VIEN).
 * Cách chạy (backend đang bật, dữ liệu mẫu mới):
 *   $env:API_URL="http://127.0.0.1:3000"; node scripts/test-admin-content.js
 * Nên chạy trên bản sao PGlite tạm để không làm thay đổi dữ liệu mẫu gốc.
 */
const BASE = process.env.API_URL || 'http://127.0.0.1:3000';
async function req(method, path, token, body) {
  const res = await fetch(BASE + path, { method, headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: 'Bearer ' + token } : {}) }, body: body === undefined ? undefined : JSON.stringify(body) });
  const text = await res.text(); let data = null; try { data = text ? JSON.parse(text) : null; } catch { data = text; }
  return { status: res.status, data };
}
let pass = 0, fail = 0;
function check(name, cond, detail) { if (cond) { pass++; console.log('PASS  ' + name); } else { fail++; console.log('FAIL  ' + name + (detail === undefined ? '' : ' -> ' + JSON.stringify(detail).slice(0, 500))); } }
function future(days) { const d = new Date(Date.now() + days * 86400000); // giờ VN xấp xỉ (UTC+7)
  const vn = new Date(d.getTime() + 7 * 3600000); const p = n => String(n).padStart(2, '0');
  return `${vn.getUTCFullYear()}-${p(vn.getUTCMonth() + 1)}-${p(vn.getUTCDate())} ${p(vn.getUTCHours())}:${p(vn.getUTCMinutes())}`; }
function past(days) { return future(-days); }
(async () => {
  const login = async (u, p) => (await req('POST', '/auth/dang-nhap', null, { ten_dang_nhap: u, mat_khau: p })).data.token;
  const admin = await login('admin', 'Admin@123');
  const teacher = await login('giaovien01', 'GiaoVien@123');
  const hv = await login('hocvien001', 'HocVien@123');
  const L19 = 19, L02 = 2;

  // ---------- THONG BAO ----------
  const nBad1 = await req('POST', '/thong-bao', admin, { lop_id: L19, tieu_de: 'ab', noi_dung: 'Nội dung đủ dài cho thông báo' });
  const nBad2 = await req('POST', '/thong-bao', admin, { lop_id: L19, tieu_de: 'Tiêu đề hợp lệ', noi_dung: 'ngắn' });
  const nBad3 = await req('POST', '/thong-bao', admin, { lop_id: 999999, tieu_de: 'Tiêu đề hợp lệ', noi_dung: 'Nội dung hợp lệ đủ dài' });
  check('thong-bao: validate tiêu đề/nội dung/lớp sai -> 400/404', [nBad1.status, nBad2.status, nBad3.status].join(',') === '400,400,404', [nBad1.status, nBad2.status, nBad3.status]);
  const nAdmin = await req('POST', '/thong-bao', admin, { lop_id: L19, tieu_de: 'Thông báo kiểm thử lớp 19', noi_dung: 'Nội dung thông báo kiểm thử từ ADMIN cho lớp 19.' });
  check('thong-bao: admin đăng lớp 19 -> 201', nAdmin.status === 201 && nAdmin.data.id && nAdmin.data.ma_lop.startsWith('ENG1-04'), nAdmin.data);
  const nTeacherOwn = await req('POST', '/thong-bao', teacher, { lop_id: L19, tieu_de: 'Thông báo từ giáo viên', noi_dung: 'Nội dung thông báo do giáo viên lớp 19 đăng.' });
  check('thong-bao: giáo viên đăng lớp mình dạy -> 201', nTeacherOwn.status === 201, nTeacherOwn.data);
  const nTeacherOther = await req('POST', '/thong-bao', teacher, { lop_id: L02, tieu_de: 'Thông báo sai lớp', noi_dung: 'Giáo viên không dạy lớp này phải bị chặn.' });
  check('thong-bao: giáo viên đăng lớp không dạy -> 403', nTeacherOther.status === 403, nTeacherOther.data);
  const nTeacherList = await req('GET', '/thong-bao', teacher);
  check('thong-bao: giáo viên chỉ thấy thông báo lớp mình dạy (L01, L19)', nTeacherList.status === 200 && nTeacherList.data.length > 0 && nTeacherList.data.every(x => x.ma_lop && (x.lop_id === 19 || x.lop_id === 1)) && nTeacherList.data.some(x => x.lop_id === 19), nTeacherList.data && nTeacherList.data.map(x => [x.lop_id, x.ma_lop]));
  const nHvPost = await req('POST', '/thong-bao', hv, { lop_id: L19, tieu_de: 'Học viên đăng', noi_dung: 'Học viên không được phép đăng thông báo.' });
  check('thong-bao: học viên đăng -> 403', nHvPost.status === 403, nHvPost.data);
  const tbClient = await req('GET', '/client/thong-bao', hv);
  check('thong-bao: học viên lớp 19 thấy thông báo mới', tbClient.data.some(x => x.id === nAdmin.data.id && x.tieu_de === 'Thông báo kiểm thử lớp 19'), tbClient.data.slice(0, 2));
  const nTeacherDelOther = await req('DELETE', '/thong-bao/' + nAdmin.data.id, teacher);
  check('thong-bao: giáo viên xóa thông báo lớp mình dạy -> 200', nTeacherDelOther.status === 200, nTeacherDelOther.data);
  const nDelAgain = await req('DELETE', '/thong-bao/' + nAdmin.data.id, admin);
  check('thong-bao: xóa lại -> 404', nDelAgain.status === 404, nDelAgain.status);
  const nDelOwn = await req('DELETE', '/thong-bao/' + nTeacherOwn.data.id, admin);
  check('thong-bao: admin xóa thông báo -> 200', nDelOwn.status === 200, nDelOwn.data);

  // ---------- HO TRO ----------
  const sBad = await req('POST', '/client/ho-tro', hv, { tieu_de: 'ab', noi_dung: 'ngắn', loai: 'HO_TRO' });
  const sCreate = await req('POST', '/client/ho-tro', hv, { tieu_de: 'Cần hỗ trợ lịch học tuần này', noi_dung: 'Tôi muốn hỏi về lịch học bù của lớp tiếng Anh tuần này.', loai: 'HO_TRO' });
  check('ho-tro: học viên gửi hợp lệ -> 201', sCreate.status === 201 && sCreate.data.yeu_cau && sCreate.data.yeu_cau.id, sCreate.data);
  const sId = sCreate.data.yeu_cau.id;
  const sListMoi = await req('GET', '/ho-tro?trang_thai=moi', admin);
  check('ho-tro: admin lọc mới thấy yêu cầu', sListMoi.status === 200 && sListMoi.data.some(x => x.id === sId && x.ho_ten === 'Nguyễn Minh Anh' && x.trang_thai === 'Moi'), sListMoi.data.slice(0, 2));
  const sHvList = await req('GET', '/ho-tro', hv);
  check('ho-tro: học viên gọi API admin -> 403', sHvList.status === 403, sHvList.status);
  const sBadStatus = await req('PATCH', `/ho-tro/${sId}/xu-ly`, admin, { trang_thai: 'XYZ', phan_hoi: 'abc' });
  const sNoReply = await req('PATCH', `/ho-tro/${sId}/xu-ly`, admin, { trang_thai: 'DaXuLy', phan_hoi: '   ' });
  check('ho-tro: trạng thái sai -> 400; DaXuLy thiếu phản hồi -> 400', sBadStatus.status === 400 && sNoReply.status === 400, [sBadStatus.data, sNoReply.data]);
  const sDang = await req('PATCH', `/ho-tro/${sId}/xu-ly`, admin, { trang_thai: 'DangXuLy', phan_hoi: 'Trung tâm đang kiểm tra lịch học bù.' });
  check('ho-tro: chuyển DangXuLy kèm phản hồi -> 200', sDang.status === 200 && sDang.data.trang_thai === 'DangXuLy' && /đang kiểm tra/.test(sDang.data.phan_hoi || ''), sDang.data);
  const sDone = await req('PATCH', `/ho-tro/${sId}/xu-ly`, admin, { trang_thai: 'DaXuLy', phan_hoi: 'Lịch học bù sẽ được thông báo trên ứng dụng vào chiều nay.' });
  check('ho-tro: DaXuLy kèm phản hồi -> 200', sDone.status === 200 && sDone.data.trang_thai === 'DaXuLy' && sDone.data.phan_hoi.length > 10, sDone.data);
  const sClientView = await req('GET', '/client/ho-tro', hv);
  const mySupport = sClientView.data.find(x => x.id === sId);
  check('ho-tro: học viên thấy phản hồi & trạng thái DaXuLy', mySupport && mySupport.trang_thai === 'DaXuLy' && /chiều nay/.test(mySupport.phan_hoi || ''), mySupport);
  const s404 = await req('PATCH', '/ho-tro/999999/xu-ly', admin, { trang_thai: 'DaXuLy', phan_hoi: 'abc' });
  check('ho-tro: id không tồn tại -> 404', s404.status === 404, s404.status);

  // ---------- TAI LIEU ----------
  const mBad = await req('POST', '/tai-lieu', admin, { lop_id: L19, tieu_de: 'Tài liệu sai loại', loai: 'XYZ' });
  const mBad2 = await req('POST', '/tai-lieu', admin, { lop_id: L19, tieu_de: '   ', loai: 'PDF' });
  check('tai-lieu: loại sai / tiêu đề trống -> 400', mBad.status === 400 && mBad2.status === 400, [mBad.status, mBad2.status]);
  const mCreate = await req('POST', '/tai-lieu', teacher, { lop_id: L19, tieu_de: 'Tài liệu kiểm thử Unit 5', mo_ta: 'Phiếu bài tập từ vựng Unit 5', loai: 'PDF', dung_luong: '1,2 MB', duong_dan: '/tai-lieu/unit5.pdf' });
  check('tai-lieu: giáo viên lớp 19 thêm tài liệu -> 201', mCreate.status === 201 && mCreate.data.id, mCreate.data);
  const mId = mCreate.data.id;
  const mOther = await req('POST', '/tai-lieu', teacher, { lop_id: L02, tieu_de: 'Tài liệu lớp khác', loai: 'PDF' });
  check('tai-lieu: giáo viên thêm lớp không dạy -> 403', mOther.status === 403, mOther.status);
  const mUpdate = await req('PUT', `/tai-lieu/${mId}`, admin, { tieu_de: 'Tài liệu kiểm thử Unit 5 (sửa)', mo_ta: 'Đã cập nhật', loai: 'BAI_DOC', dung_luong: '2 MB', duong_dan: '/tai-lieu/unit5-v2.pdf' });
  check('tai-lieu: admin sửa tài liệu -> 200', mUpdate.status === 200 && mUpdate.data.tieu_de.includes('(sửa)') && mUpdate.data.loai === 'BAI_DOC', mUpdate.data);
  const mClientList = await req('GET', '/client/tai-lieu?lop_id=' + L19, hv);
  check('tai-lieu: học viên lớp 19 thấy tài liệu mới', mClientList.status === 200 && mClientList.data.some(x => x.id === mId), mClientList.data.slice(0, 2));
  const mHvPost = await req('POST', '/tai-lieu', hv, { lop_id: L19, tieu_de: 'HV thêm', loai: 'PDF' });
  check('tai-lieu: học viên thêm -> 403', mHvPost.status === 403, mHvPost.status);
  const mDel = await req('DELETE', `/tai-lieu/${mId}`, teacher);
  const mDel2 = await req('DELETE', `/tai-lieu/${mId}`, admin);
  check('tai-lieu: xóa -> 200, xóa lại -> 404', mDel.status === 200 && mDel2.status === 404, [mDel.status, mDel2.status]);

  // ---------- BAI TAP + CHAM BAI ----------
  const aBad1 = await req('POST', '/bai-tap', admin, { lop_id: L19, tieu_de: 'Bài tập quá hạn mở', diem_toi_da: 10, trang_thai: 'DangMo', han_nop: past(1) });
  const aBad2 = await req('POST', '/bai-tap', admin, { lop_id: L19, tieu_de: 'Bài tập điểm tối đa sai', diem_toi_da: 11, trang_thai: 'DangMo' });
  const aBad3 = await req('POST', '/bai-tap', admin, { lop_id: L19, tieu_de: 'Bài tập loại sai', loai: 'XYZ', trang_thai: 'DangMo' });
  const aBad4 = await req('POST', '/bai-tap', admin, { lop_id: L19, tieu_de: 'Bài tập hạn sai', han_nop: '31/12/2026 25:99', trang_thai: 'DangMo' });
  check('bai-tap: hạn quá khứ khi đang mở / điểm tối đa sai / loại sai / hạn sai -> 400', [aBad1, aBad2, aBad3, aBad4].every(x => x.status === 400), [aBad1.status, aBad2.status, aBad3.status, aBad4.status]);
  const aCreate = await req('POST', '/bai-tap', teacher, { lop_id: L19, tieu_de: 'Bài tập kiểm thử Unit 5', mo_ta: 'Viết đoạn văn 100 từ', loai: 'BAI_TAP', han_nop: future(2), diem_toi_da: 10, trang_thai: 'DangMo' });
  check('bai-tap: giáo viên tạo bài tập lớp 19 -> 201', aCreate.status === 201 && aCreate.data.id, aCreate.data);
  const aId = aCreate.data.id;
  const aOther = await req('POST', '/bai-tap', teacher, { lop_id: L02, tieu_de: 'Bài tập lớp khác', diem_toi_da: 10, trang_thai: 'DangMo' });
  check('bai-tap: giáo viên tạo lớp không dạy -> 403', aOther.status === 403, aOther.status);
  const aList = await req('GET', '/bai-tap?lop=' + L19, admin);
  const aRow = aList.data.find(x => x.id === aId);
  check('bai-tap: danh sách có số học viên / bài nộp / đã chấm', aList.status === 200 && aRow && aRow.so_hoc_vien > 0 && aRow.so_bai_nop === 0 && aRow.so_da_cham === 0, aRow);
  const aHvSubmit = await req('POST', `/client/bai-tap/${aId}/nop`, hv, { noi_dung: 'Bài làm kiểm thử của học viên Minh Anh cho Unit 5.' });
  check('bai-tap: học viên lớp 19 nộp bài -> 201', aHvSubmit.status === 201, aHvSubmit.data);
  const aBaiLam = await req('GET', `/bai-tap/${aId}/bai-lam`, teacher);
  const hvRow = aBaiLam.data && aBaiLam.data.bai_lam && aBaiLam.data.bai_lam.find(x => x.hoc_vien_id === 1);
  check('bai-tap: danh sách chấm bài có học viên đã nộp', aBaiLam.status === 200 && hvRow && hvRow.bai_lam_id && hvRow.trang_thai === 'DaNop', aBaiLam.data && aBaiLam.data.bai_lam && aBaiLam.data.bai_lam.slice(0, 2));
  const blId = hvRow.bai_lam_id;
  const gBad1 = await req('PATCH', `/bai-tap/bai-lam/${blId}/cham`, teacher, { diem: 11, nhan_xet: 'Sai điểm' });
  const gBad2 = await req('PATCH', `/bai-tap/bai-lam/${blId}/cham`, teacher, { diem: '', nhan_xet: '' });
  const gBad3 = await req('PATCH', `/bai-tap/bai-lam/${blId}/cham`, teacher, { diem: 5, nhan_xet: 'x'.repeat(501) });
  check('cham-bai: điểm 11 / thiếu điểm / nhận xét > 500 -> 400', [gBad1, gBad2, gBad3].every(x => x.status === 400), [gBad1.status, gBad2.status, gBad3.status]);
  const gOk = await req('PATCH', `/bai-tap/bai-lam/${blId}/cham`, teacher, { diem: 8.5, nhan_xet: 'Bài viết tốt, cần chú ý ngữ pháp thì quá khứ.' });
  check('cham-bai: chấm 8.5 + nhận xét -> 200 DaCham', gOk.status === 200 && gOk.data.trang_thai === 'DaCham' && Number(gOk.data.diem) === 8.5, gOk.data);
  const aClientDetail = await req('GET', `/client/bai-tap/${aId}`, hv);
  check('cham-bai: học viên thấy điểm 8.5 + nhận xét + DaCham', aClientDetail.status === 200 && Number(aClientDetail.data.diem) === 8.5 && /ngữ pháp/.test(aClientDetail.data.nhan_xet || '') && aClientDetail.data.tinh_trang === 'DaCham', aClientDetail.data);
  const aPutReduce = await req('PUT', `/bai-tap/${aId}`, admin, { lop_id: L19, tieu_de: 'Bài tập kiểm thử Unit 5', loai: 'BAI_TAP', han_nop: future(2), diem_toi_da: 8, trang_thai: 'DangMo' });
  check('bai-tap: giảm điểm tối đa dưới điểm đã chấm (8 < 8.5) -> 400', aPutReduce.status === 400, aPutReduce.data);
  const aPutMove = await req('PUT', `/bai-tap/${aId}`, admin, { lop_id: L02, tieu_de: 'Bài tập kiểm thử Unit 5', loai: 'BAI_TAP', han_nop: future(2), diem_toi_da: 10, trang_thai: 'DangMo' });
  check('bai-tap: đổi lớp khi đã có bài nộp -> 409', aPutMove.status === 409, aPutMove.data);
  const aDelHas = await req('DELETE', `/bai-tap/${aId}`, admin);
  check('bai-tap: xóa bài tập đã có bài nộp -> 409', aDelHas.status === 409, aDelHas.data);
  // Bài tập 2: đóng rồi học viên không nộp được
  const a2 = await req('POST', '/bai-tap', admin, { lop_id: L19, tieu_de: 'Bài tập kiểm thử đã đóng', loai: 'BAI_TAP', han_nop: future(3), diem_toi_da: 5, trang_thai: 'DangMo' });
  check('bai-tap: tạo bài tập 2 (điểm tối đa 5) -> 201', a2.status === 201, a2.data);
  const a2Id = a2.data.id;
  // chấm điểm > điểm tối đa 5 trên bài tập 2 (sau khi HV nộp)
  const sub2 = await req('POST', `/client/bai-tap/${a2Id}/nop`, hv, { noi_dung: 'Bài làm kiểm thử cho bài tập điểm tối đa 5.' });
  const bl2 = sub2.data && sub2.data.bai_lam && sub2.data.bai_lam.id;
  const gOver = await req('PATCH', `/bai-tap/bai-lam/${bl2}/cham`, admin, { diem: 6, nhan_xet: 'Vượt điểm tối đa' });
  check('cham-bai: điểm 6 > điểm tối đa 5 -> 400', gOver.status === 400, gOver.data);
  const a2Close = await req('PUT', `/bai-tap/${a2Id}`, admin, { lop_id: L19, tieu_de: 'Bài tập kiểm thử đã đóng', loai: 'BAI_TAP', han_nop: future(3), diem_toi_da: 5, trang_thai: 'DaDong' });
  check('bai-tap: chuyển DaDong -> 200', a2Close.status === 200 && a2Close.data.trang_thai === 'DaDong', a2Close.data);
  // hocvien001 đã có BaiLam DaNop ở bài 2 -> nộp lại khi đã đóng phải 409
  const sub2Closed = await req('POST', `/client/bai-tap/${a2Id}/nop`, hv, { noi_dung: 'Bài làm mới khi bài tập đã đóng.' });
  check('bai-tap: nộp bài khi bài tập đã đóng -> 409', sub2Closed.status === 409 && /đã đóng/.test(sub2Closed.data.message || ''), sub2Closed.data);
  const aClientList = await req('GET', '/client/bai-tap?lop_id=' + L19, hv);
  const a2Client = aClientList.data.find(x => x.id === a2Id);
  check('bai-tap client: bài đã đóng có trang_thai DaDong, co_the_nop=false', a2Client && a2Client.trang_thai === 'DaDong' && a2Client.co_the_nop === false, a2Client && { tt: a2Client.trang_thai, nop: a2Client.co_the_nop });
  const a3 = await req('POST', '/bai-tap', admin, { lop_id: L19, tieu_de: 'Bài tập kiểm thử xóa được', loai: 'BAI_TAP', han_nop: future(3), diem_toi_da: 10, trang_thai: 'DangMo' });
  const a3Del = await req('DELETE', `/bai-tap/${a3.data.id}`, admin);
  check('bai-tap: xóa bài tập chưa có bài nộp -> 200', a3.status === 201 && a3Del.status === 200, [a3.status, a3Del.status]);

  // ---------- TIN TUC ----------
  const tBad1 = await req('POST', '/tin-tuc', admin, { tieu_de: 'ab', noi_dung: 'Nội dung tin tức đủ dài để hợp lệ nhé.' });
  const tBad2 = await req('POST', '/tin-tuc', admin, { tieu_de: 'Tin tức hợp lệ', noi_dung: 'ngắn' });
  const tBad3 = await req('POST', '/tin-tuc', admin, { tieu_de: 'Tin tức hợp lệ', noi_dung: 'Nội dung tin tức đủ dài để hợp lệ nhé.', danh_muc: 'x'.repeat(51) });
  check('tin-tuc: tiêu đề ngắn / nội dung ngắn / danh mục dài -> 400', [tBad1, tBad2, tBad3].every(x => x.status === 400), [tBad1.status, tBad2.status, tBad3.status]);
  const tCreate = await req('POST', '/tin-tuc', admin, { tieu_de: 'Tin tức kiểm thử tháng 12', tom_tat: 'Tóm tắt ngắn', noi_dung: 'Nội dung chi tiết tin tức kiểm thử do ADMIN đăng lên hệ thống.', danh_muc: 'Sự kiện', ghim: true });
  check('tin-tuc: admin đăng tin -> 201', tCreate.status === 201 && tCreate.data.id && tCreate.data.ghim === true, tCreate.data);
  const tId = tCreate.data.id;
  const tUpdate = await req('PUT', `/tin-tuc/${tId}`, admin, { tieu_de: 'Tin tức kiểm thử đã cập nhật', tom_tat: 'Tóm tắt mới', noi_dung: 'Nội dung chi tiết tin tức kiểm thử đã được cập nhật bởi ADMIN.', danh_muc: 'Thông báo', ghim: false });
  check('tin-tuc: admin sửa tin -> 200', tUpdate.status === 200 && tUpdate.data.tieu_de.includes('cập nhật') && tUpdate.data.ghim === false, tUpdate.data);
  const tClientList = await req('GET', '/client/tin-tuc', hv);
  check('tin-tuc: học viên thấy tin mới', tClientList.status === 200 && tClientList.data.some(x => x.id === tId), tClientList.data.slice(0, 2));
  const tHvPost = await req('POST', '/tin-tuc', hv, { tieu_de: 'Tin học viên', noi_dung: 'Nội dung tin tức học viên không được phép đăng.' });
  const tTeacherGet = await req('GET', '/tin-tuc', teacher);
  check('tin-tuc: học viên đăng / giáo viên gọi API quản lý tin -> 403', tHvPost.status === 403 && tTeacherGet.status === 403, [tHvPost.status, tTeacherGet.status]);
  const tDel = await req('DELETE', `/tin-tuc/${tId}`, admin);
  const tDelAgain = await req('DELETE', `/tin-tuc/${tId}`, admin);
  check('tin-tuc: xóa -> 200, xóa lại -> 404', tDel.status === 200 && tDelAgain.status === 404, [tDel.status, tDelAgain.status]);

  console.log(`\nKết quả: ${pass} PASS / ${fail} FAIL`);
  process.exit(fail ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });

