require('dotenv').config();
const express = require('express');
const cors = require('cors');
const db = require('./config/db');

const app = express();
app.use(cors());
app.use(express.json({ limit: '1mb' }));

app.get('/health', async (req, res) => {
  try {
    await db.query('SELECT 1');
    res.json({ status: 'ok', service: 'trung-tam-ngoai-ngu-backend' });
  } catch {
    res.status(503).json({ status: 'error', message: 'Database unavailable' });
  }
});

app.use('/auth', require('./routes/auth.routes'));
app.use('/dashboard', require('./routes/dashboard.routes'));
app.use('/mon-hoc', require('./routes/monhoc.routes'));
app.use('/khoa-hoc', require('./routes/khoahoc.routes'));
app.use('/phong-hoc', require('./routes/phonghoc.routes'));
app.use('/giao-vien', require('./routes/giaovien.routes'));
app.use('/hoc-vien', require('./routes/hocvien.routes'));
app.use('/lop-hoc', require('./routes/lop.routes'));
app.use('/buoi-hoc', require('./routes/buoihoc.routes'));
app.use('/diem-danh', require('./routes/diemdanh.routes'));
app.use('/diem', require('./routes/diem.routes'));
app.use('/dau-diem', require('./routes/daudiem.routes'));
app.use('/thong-bao', require('./routes/thongbao.routes'));
app.use('/bao-cao', require('./routes/baocao.routes'));
app.use('/client', require('./routes/client.routes'));
app.use('/', require('./routes/hocphi.routes'));

app.use((req, res) => res.status(404).json({ message: 'Không tìm thấy API' }));
app.use((err, req, res, next) => {
  console.error(err);
  if (err.code === '23505') return res.status(409).json({ message: 'Dữ liệu bị trùng' });
  if (err.code === '23503') {
    return res.status(409).json({ message: 'Không thể xóa hoặc cập nhật vì dữ liệu đang được tham chiếu' });
  }
  if (err.code === '23514') return res.status(400).json({ message: 'Dữ liệu vi phạm ràng buộc' });
  if (err.code === '22P02') return res.status(400).json({ message: 'Dữ liệu không đúng định dạng' });
  if (err.code === 'P0001') return res.status(409).json({ message: err.message });
  res.status(500).json({
    message: 'Lỗi máy chủ',
    detail: process.env.NODE_ENV === 'development' ? err.message : undefined
  });
});

const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`API đang chạy tại http://localhost:${port}`));
