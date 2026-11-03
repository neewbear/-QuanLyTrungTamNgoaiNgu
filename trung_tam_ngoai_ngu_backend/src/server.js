require('dotenv').config();
const express = require('express');
const cors = require('cors');
const db = require('./config/db');

const app = express();
app.use(cors());
app.use(express.json({ limit: '1mb' }));

app.get('/health', async (req,res) => {
  try {
    await db.query('SELECT 1');
    res.json({ status: 'ok', service: 'trung-tam-ngoai-ngu-backend' });
  } catch {
    res.status(503).json({ status: 'error', message: 'Database unavailable' });
  }
});

app.use('/auth', require('./routes/auth.routes'));
app.use('/lop-hoc', require('./routes/lop.routes'));
app.use('/hoc-vien', require('./routes/hocvien.routes'));
app.use('/diem-danh', require('./routes/diemdanh.routes'));
app.use('/diem', require('./routes/diem.routes'));
app.use('/', require('./routes/hocphi.routes'));
app.use('/bao-cao', require('./routes/baocao.routes'));

app.use((req,res)=>res.status(404).json({message:'Khong tim thay API'}));
app.use((err,req,res,next)=>{
  console.error(err);
  if (err.code === '23503') return res.status(400).json({message:'Du lieu tham chieu khong ton tai'});
  if (err.code === '23505') return res.status(409).json({message:'Du lieu bi trung'});
  res.status(500).json({message:'Loi may chu', detail: process.env.NODE_ENV === 'development' ? err.message : undefined});
});

const port=process.env.PORT || 3000;
app.listen(port,()=>console.log(`API dang chay tai http://localhost:${port}`));
