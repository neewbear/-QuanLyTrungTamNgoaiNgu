/**
 * Sinh sơ đồ ERD và Use Case dạng SVG cho báo cáo.
 * Chạy: node scripts/gen-diagrams.js
 */
const fs = require('fs');
const path = require('path');

const outDir = path.join(__dirname, '..', '..', 'docs', 'assets');
fs.mkdirSync(outDir, { recursive: true });

function esc(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

/* ================= ERD ================= */
const W = 1680, H = 1090;
const BW = 236, BH = 84;
const tables = [
  { id: 'NguoiDung', x: 40, y: 95, note: 'PK NguoiDungId · vai trò 4 loại', color: '#1e3a5f' },
  { id: 'GiaoVien', x: 330, y: 95, note: 'PK GiaoVienId · FK NguoiDungId', color: '#166534' },
  { id: 'HocVien', x: 620, y: 95, note: 'PK HocVienId · FK NguoiDungId, PhuHuynhNguoiDungId', color: '#166534' },
  { id: 'PhongHoc', x: 910, y: 95, note: 'PK PhongId · sức chứa', color: '#7c2d12' },
  { id: 'MonHoc', x: 1200, y: 95, note: 'PK MonId · tên môn', color: '#7c2d12' },

  { id: 'KhoaHoc', x: 1200, y: 285, note: 'PK KhoaHocId · FK MonId', color: '#7c2d12' },
  { id: 'DauDiem', x: 1200, y: 485, note: 'PK DauDiemId · FK KhoaHocId', color: '#7c2d12' },

  { id: 'LopHoc', x: 620, y: 305, note: 'PK LopHocId · FK KhoaHocId, GiaoVienId, PhongId', color: '#1e40af', main: true },
  { id: 'LichLop', x: 960, y: 305, note: 'PK LichLopId · FK LopHocId', color: '#6b21a8' },
  { id: 'BuoiHoc', x: 960, y: 485, note: 'PK BuoiHocId · FK LopHocId', color: '#6b21a8' },
  { id: 'ThongBaoLop', x: 960, y: 675, note: 'PK ThongBaoId · FK LopHocId', color: '#6b21a8' },

  { id: 'GhiDanh', x: 330, y: 505, note: 'PK GhiDanhId · FK HocVienId, LopHocId', color: '#1e40af' },
  { id: 'PhieuThu', x: 330, y: 705, note: 'PK PhieuThuId · FK GhiDanhId', color: '#1e40af' },

  { id: 'DiemDanh', x: 620, y: 675, note: 'PK DiemDanhId · FK BuoiHocId, HocVienId', color: '#6b21a8' },
  { id: 'Diem', x: 620, y: 865, note: 'PK DiemId · FK HocVienId, LopHocId, DauDiemId', color: '#6b21a8' }
];

const byId = Object.fromEntries(tables.map(t => [t.id, t]));
const center = t => ({ x: t.x + BW / 2, y: t.y + BH / 2 });

function edgePoint(t, toward) {
  const c = center(t);
  const dx = toward.x - c.x, dy = toward.y - c.y;
  const hw = BW / 2 + 3, hh = BH / 2 + 3;
  const scale = Math.min(hw / Math.abs(dx || 1e-6), hh / Math.abs(dy || 1e-6));
  return { x: c.x + dx * scale, y: c.y + dy * scale };
}

const rels = [
  ['NguoiDung', 'GiaoVien', '1—1'],
  ['NguoiDung', 'HocVien', '1—n'],
  ['MonHoc', 'KhoaHoc', '1—n'],
  ['KhoaHoc', 'LopHoc', '1—n'],
  ['GiaoVien', 'LopHoc', '1—n'],
  ['PhongHoc', 'LopHoc', '1—n'],
  ['LopHoc', 'LichLop', '1—n'],
  ['LopHoc', 'GhiDanh', '1—n'],
  ['HocVien', 'GhiDanh', '1—n'],
  ['LopHoc', 'BuoiHoc', '1—n'],
  ['BuoiHoc', 'DiemDanh', '1—n'],
  ['HocVien', 'DiemDanh', '1—n'],
  ['KhoaHoc', 'DauDiem', '1—n'],
  ['HocVien', 'Diem', '1—n'],
  ['LopHoc', 'Diem', '1—n'],
  ['DauDiem', 'Diem', '1—n'],
  ['GhiDanh', 'PhieuThu', '1—n'],
  ['LopHoc', 'ThongBaoLop', '1—n']
];

let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif">
<defs>
  <marker id="arrow" markerWidth="10" markerHeight="10" refX="8" refY="3" orient="auto" markerUnits="strokeWidth">
    <path d="M0,0 L0,6 L9,3 z" fill="#64748b"/>
  </marker>
  <filter id="shadow" x="-10%" y="-10%" width="120%" height="130%">
    <feDropShadow dx="0" dy="2" stdDeviation="3" flood-color="#0f172a" flood-opacity="0.16"/>
  </filter>
</defs>
<rect width="${W}" height="${H}" fill="#f8fafc"/>
<text x="${W / 2}" y="32" text-anchor="middle" font-size="26" font-weight="700" fill="#0f172a">SƠ ĐỒ ERD – 15 bảng</text>
<text x="${W / 2}" y="58" text-anchor="middle" font-size="14" fill="#64748b">Hệ thống quản lý trung tâm ngoại ngữ – tin học · Nhóm Sào La</text>
`;

// relationship lines first (under boxes)
for (const [a, b, label] of rels) {
  const ta = byId[a], tb = byId[b];
  const p1 = edgePoint(ta, center(tb));
  const p2 = edgePoint(tb, center(ta));
  const mx = (p1.x + p2.x) / 2, my = (p1.y + p2.y) / 2;
  svg += `<line x1="${p1.x.toFixed(1)}" y1="${p1.y.toFixed(1)}" x2="${p2.x.toFixed(1)}" y2="${p2.y.toFixed(1)}" stroke="#94a3b8" stroke-width="1.6" marker-end="url(#arrow)" stroke-linecap="round"/>`;
  svg += `<rect x="${mx - 16}" y="${my - 11}" width="32" height="20" rx="5" fill="#f8fafc" opacity="0.92"/>`;
  svg += `<text x="${mx}" y="${my + 4}" text-anchor="middle" font-size="11" fill="#475569">${label}</text>`;
}

for (const t of tables) {
  svg += `<g filter="url(#shadow)">
  <rect x="${t.x}" y="${t.y}" width="${BW}" height="${BH}" rx="10" fill="#fff" stroke="${t.color}" stroke-width="${t.main ? 3 : 1.6}"/>
  <rect x="${t.x}" y="${t.y}" width="${BW}" height="27" rx="10" fill="${t.color}"/>
  <rect x="${t.x}" y="${t.y + 17}" width="${BW}" height="10" fill="${t.color}"/>
  <text x="${t.x + 12}" y="${t.y + 19}" font-size="15" font-weight="700" fill="#fff">${esc(t.id)}</text>
  <text x="${t.x + 12}" y="${t.y + 49}" font-size="10.5" fill="#334155">${esc(t.note.length > 38 ? t.note.slice(0, 37) + '…' : t.note)}</text>
  <text x="${t.x + 12}" y="${t.y + 68}" font-size="10" fill="#64748b">${t.main ? 'Bảng trung tâm' : 'Bảng dữ liệu'}</text>
</g>`;
}

svg += `<g font-size="12" fill="#475569">
<rect x="40" y="985" width="1600" height="55" rx="8" fill="#fff" stroke="#e2e8f0"/>
<text x="60" y="1008" font-weight="700" fill="#0f172a">Chú thích:</text>
<text x="150" y="1008">PK = khóa chính</text>
<text x="300" y="1008">FK = khóa ngoại thật (ON DELETE/UPDATE theo nghiệp vụ)</text>
<text x="760" y="1008">1—n = một-nhiều</text>
<text x="900" y="1008">15 bảng · 9 function · 2 trigger · RLS bật cho bảng nghiệp vụ</text>
<text x="60" y="1030">Luồng nghiệp vụ: KhoaHoc → LopHoc → (LichLop, BuoiHoc, GhiDanh, ThongBaoLop) → (DiemDanh, Diem, PhieuThu)</text>
</g>
</svg>`;

fs.writeFileSync(path.join(outDir, 'erd.svg'), svg, 'utf8');

/* ================= USE CASE ================= */
const UW = 1600, UH = 1010;
const usecases = [
  { id: 'UC01', name: 'Quản lý khóa học', x: 320, y: 135 },
  { id: 'UC02', name: 'Quản lý lớp & lịch', x: 660, y: 135 },
  { id: 'UC03', name: 'Quản lý học viên', x: 1000, y: 135 },
  { id: 'UC04', name: 'Ghi danh & sĩ số', x: 320, y: 245 },
  { id: 'UC05', name: 'Điểm danh 4 trạng thái', x: 660, y: 245 },
  { id: 'UC06', name: 'Nhập điểm & tổng kết', x: 1000, y: 245 },
  { id: 'UC07', name: 'Học phí & công nợ', x: 320, y: 355 },
  { id: 'UC08', name: 'Quản lý giáo viên', x: 660, y: 355 },
  { id: 'UC09', name: 'Báo cáo thống kê', x: 1000, y: 355 },
  { id: 'UC10', name: 'Đăng nhập / đăng ký', x: 320, y: 470 },
  { id: 'UC11', name: 'Xem lớp đang học', x: 660, y: 470 },
  { id: 'UC12', name: 'Xem lịch tuần', x: 1000, y: 470 },
  { id: 'UC13', name: 'Xem chuyên cần', x: 320, y: 580 },
  { id: 'UC14', name: 'Xem điểm đã công bố', x: 660, y: 580 },
  { id: 'UC15', name: 'Xem công nợ / lịch sử', x: 1000, y: 580 },
  { id: 'UC16', name: 'Đăng ký lớp còn chỗ', x: 320, y: 690 },
  { id: 'UC17', name: 'Hủy đăng ký / hoàn tác', x: 660, y: 690 },
  { id: 'UC18', name: 'Nhận thông báo', x: 1000, y: 690 }
];
const ucenter = u => ({ x: u.x + 150, y: u.y + 36 });

let use = `<svg xmlns="http://www.w3.org/2000/svg" width="${UW}" height="${UH}" viewBox="0 0 ${UW} ${UH}" font-family="Segoe UI, Arial, sans-serif">
<rect width="${UW}" height="${UH}" fill="#f8fafc"/>
<text x="${UW / 2}" y="40" text-anchor="middle" font-size="26" font-weight="700" fill="#0f172a">SƠ ĐỒ USE CASE TỔNG QUÁT</text>
<text x="${UW / 2}" y="66" text-anchor="middle" font-size="14" fill="#64748b">4 tác nhân · 18 use case chính</text>
<rect x="290" y="110" width="1070" height="655" rx="18" fill="#fff" stroke="#1e40af" stroke-width="2"/>
<text x="825" y="102" text-anchor="middle" font-size="13" font-weight="700" fill="#1e40af">HỆ THỐNG QUẢN LÝ TRUNG TÂM</text>
`;

function actor(x, y, label, sub) {
  return `<g>
  <circle cx="${x}" cy="${y}" r="18" fill="#fff" stroke="#0f172a" stroke-width="2.4"/>
  <line x1="${x}" y1="${y + 18}" x2="${x}" y2="${y + 58}" stroke="#0f172a" stroke-width="2.4"/>
  <line x1="${x - 24}" y1="${y + 32}" x2="${x + 24}" y2="${y + 32}" stroke="#0f172a" stroke-width="2.4"/>
  <line x1="${x}" y1="${y + 58}" x2="${x - 20}" y2="${y + 88}" stroke="#0f172a" stroke-width="2.4"/>
  <line x1="${x}" y1="${y + 58}" x2="${x + 20}" y2="${y + 88}" stroke="#0f172a" stroke-width="2.4"/>
  <text x="${x}" y="${y + 112}" text-anchor="middle" font-size="15" font-weight="700" fill="#0f172a">${esc(label)}</text>
  <text x="${x}" y="${y + 130}" text-anchor="middle" font-size="11.5" fill="#64748b">${esc(sub)}</text>
  </g>`;
}

use += actor(90, 240, 'Quản trị viên', 'ADMIN / STAFF');
use += actor(90, 640, 'Giáo viên', 'GIAO_VIEN');
use += actor(1490, 400, 'Học viên', 'HOC_VIEN');
use += actor(1490, 810, 'Phụ huynh', 'PHU_HUYNH');

const links = [
  ['A', 'UC01'], ['A', 'UC02'], ['A', 'UC03'], ['A', 'UC04'],
  ['A', 'UC05'], ['A', 'UC06'], ['A', 'UC07'], ['A', 'UC08'], ['A', 'UC09'],
  ['G', 'UC02'], ['G', 'UC05'], ['G', 'UC06'], ['G', 'UC14'],
  ['S', 'UC10'], ['S', 'UC11'], ['S', 'UC12'], ['S', 'UC13'],
  ['S', 'UC14'], ['S', 'UC15'], ['S', 'UC16'], ['S', 'UC17'], ['S', 'UC18'],
  ['P', 'UC10'], ['P', 'UC11'], ['P', 'UC12'], ['P', 'UC13'],
  ['P', 'UC14'], ['P', 'UC15'], ['P', 'UC18']
];

const anchor = { A: { x: 120, y: 270 }, G: { x: 120, y: 670 }, S: { x: 1460, y: 430 }, P: { x: 1460, y: 840 } };
const uById = Object.fromEntries(usecases.map(u => [u.id, u]));
for (const [actorKey, uid] of links) {
  const u = uById[uid];
  const c = ucenter(u);
  const left = actorKey === 'A' || actorKey === 'G';
  const a = anchor[actorKey];
  const sx = left ? a.x + 10 : a.x - 10;
  const tx = left ? u.x : u.x + 300;
  const ctrl = left ? 240 : 1390;
  use += `<path d="M${sx},${a.y} C${ctrl},${a.y} ${ctrl},${c.y} ${tx},${c.y}" fill="none" stroke="#93c5fd" stroke-width="1.4" opacity="0.9"/>`;
}

for (const u of usecases) {
  use += `<g>
  <ellipse cx="${u.x + 150}" cy="${u.y + 36}" rx="150" ry="36" fill="#eff6ff" stroke="#2563eb" stroke-width="1.8"/>
  <text x="${u.x + 150}" y="${u.y + 32}" text-anchor="middle" font-size="13.5" font-weight="600" fill="#1e3a8a">${esc(u.name)}</text>
  <text x="${u.x + 150}" y="${u.y + 49}" text-anchor="middle" font-size="10" fill="#60a5fa">${u.id}</text>
  </g>`;
}

use += `<text x="${UW / 2}" y="${UH - 18}" text-anchor="middle" font-size="12" fill="#64748b">Ghi chú: mọi use case (trừ đăng nhập/đăng ký) đều yêu cầu JWT hợp lệ; quyền được kiểm tra ở server.</text>
</svg>`;

fs.writeFileSync(path.join(outDir, 'usecase.svg'), use, 'utf8');

console.log('Đã tạo:', path.join(outDir, 'erd.svg'));
console.log('Đã tạo:', path.join(outDir, 'usecase.svg'));
