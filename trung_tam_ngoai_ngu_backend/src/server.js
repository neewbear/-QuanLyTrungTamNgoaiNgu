require('dotenv').config();
const path = require('node:path');
const fs = require('node:fs');
const express = require('express');
const cors = require('cors');
const db = require('./config/db');
const config = require('./config/env');
const requestLogger = require('./middleware/requestLogger');

const app = express();
// Render/Cloudflare dat API sau proxy, can trust de req.ip la IP nguoi dung.
app.set('trust proxy', 1);

const corsOptions = config.corsOrigins.length
  ? {
      origin(origin, callback) {
        // Cho phep request khong co Origin (curl, Postman, health check).
        if (!origin || config.corsOrigins.includes(origin)) return callback(null, true);
        return callback(null, false);
      }
    }
  : {};

app.use(cors(corsOptions));
app.use(express.json({ limit: '1mb' }));
if (config.logRequests) app.use(requestLogger);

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
app.use('/ho-tro', require('./routes/hotro.routes'));
app.use('/tai-lieu', require('./routes/tailieu.routes'));
app.use('/bai-tap', require('./routes/baitap.routes'));
app.use('/tin-tuc', require('./routes/tintuc.routes'));
app.use('/bao-cao', require('./routes/baocao.routes'));
app.use('/client', require('./routes/client.routes'));
app.use('/yeu-cau-huy', require('./routes/yeucauhuy.routes'));
app.use('/', require('./routes/hocphi.routes'));

// Flutter web build (nếu có) được phục vụ cùng origin với API.
const publicDir = path.join(__dirname, '..', 'public');
const indexFile = path.join(publicDir, 'index.html');
if (fs.existsSync(publicDir)) {
  app.use(express.static(publicDir));
  app.get('*', (req, res, next) => {
    if (!req.accepts('html') || !fs.existsSync(indexFile)) return next();
    res.sendFile(indexFile);
  });
}

app.use((req, res) => res.status(404).json({ message: 'Không tìm thấy API' }));
app.use((err, req, res, next) => {
  console.error(err);
  // PGlite (dùng khi chạy thử cục bộ) không trả SQLSTATE, nên nhận diện bổ sung qua thông điệp.
  const message = err.message || '';
  if (err.code === '23505' || /duplicate key value violates unique constraint/i.test(message)) {
    return res.status(409).json({ message: 'Dữ liệu bị trùng' });
  }
  if (err.code === '23503' || /violates foreign key constraint/i.test(message)) {
    return res.status(409).json({ message: 'Không thể xóa hoặc cập nhật vì dữ liệu đang được tham chiếu' });
  }
  if (err.code === '23514' || /violates check constraint/i.test(message)) {
    return res.status(400).json({ message: 'Dữ liệu vi phạm ràng buộc' });
  }
  if (err.code === '22P02' || /invalid input syntax/i.test(message)) {
    return res.status(400).json({ message: 'Dữ liệu không đúng định dạng' });
  }
  if (err.code === 'P0001') return res.status(409).json({ message: err.message });
  res.status(500).json({
    message: 'Lỗi máy chủ',
    detail: process.env.NODE_ENV === 'development' ? err.message : undefined
  });
});

const port = config.port;
let server;

(async () => {
  if (db.ready) {
    console.log(process.env.PGLITE_SKIP_INIT === 'true'
      ? 'Đang mở CSDL demo PGlite (dữ liệu đóng gói sẵn)...'
      : 'Đang khởi tạo CSDL demo PGlite (schema + seed + tài khoản)...');
    await db.ready;
    console.log('CSDL demo sẵn sàng.');
  }
  server = app.listen(port, '0.0.0.0', () => {
    console.log(`API đang chạy tại http://localhost:${port} (0.0.0.0:${port})`);
  });
})().catch((err) => {
  console.error('Không khởi động được máy chủ:', err);
  process.exit(1);
});

/**
 * Render/Cloudflare gui SIGTERM khi restart hoac deploy phien ban moi.
 * Dong server va pool gon gang de khong treo ket noi.
 */
async function shutdown(signal) {
  console.log(`\nNhận ${signal}, đang tắt server...`);
  if (!server) {
    process.exit(0);
    return;
  }

  const forceTimer = setTimeout(() => {
    console.error('Tắt server quá lâu, buộc phải thoát.');
    process.exit(1);
  }, 10000);
  forceTimer.unref();

  server.close(async () => {
    try {
      if (db.pool && typeof db.pool.end === 'function') {
        await db.pool.end();
      }
    } catch (err) {
      console.error('Lỗi khi đóng kết nối CSDL:', err.message);
    }
    clearTimeout(forceTimer);
    process.exit(0);
  });
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
