const router=require('express').Router();
const db=require('../config/db');
const {authenticate,authorize}=require('../middleware/auth');
const asyncHandler=require('../utils/asyncHandler');

router.post('/phieu-thu',authenticate,authorize('ADMIN','STAFF'),asyncHandler(async(req,res)=>{
  const {ghi_danh_id,so_tien,hinh_thuc,ghi_chu}=req.body;
  if(!ghi_danh_id || !(Number(so_tien)>0) || !['TIEN_MAT','CHUYEN_KHOAN'].includes(hinh_thuc))
    return res.status(400).json({message:'Thong tin phieu thu khong hop le'});
  const r=await db.query(`
    INSERT INTO phieu_thu(ghi_danh_id,so_tien,hinh_thuc,nguoi_thu_id,ghi_chu)
    VALUES($1,$2,$3,$4,$5) RETURNING *`,
  [ghi_danh_id,so_tien,hinh_thuc,req.user.id,ghi_chu||null]);
  res.status(201).json(r.rows[0]);
}));

router.get('/cong-no',authenticate,authorize('ADMIN','STAFF'),asyncHandler(async(req,res)=>{
  const r=await db.query(`
    SELECT gd.id AS ghi_danh_id,hv.id AS hoc_vien_id,hv.ho_ten,lh.ma_lop,
           kh.hoc_phi,COALESCE(SUM(pt.so_tien),0) AS da_dong,
           GREATEST(kh.hoc_phi-COALESCE(SUM(pt.so_tien),0),0) AS con_no
    FROM ghi_danh gd JOIN hoc_vien hv ON hv.id=gd.hoc_vien_id
    JOIN lop_hoc lh ON lh.id=gd.lop_id JOIN khoa_hoc kh ON kh.id=lh.khoa_hoc_id
    LEFT JOIN phieu_thu pt ON pt.ghi_danh_id=gd.id
    WHERE gd.trang_thai='DANG_HOC'
    GROUP BY gd.id,hv.id,hv.ho_ten,lh.ma_lop,kh.hoc_phi
    HAVING kh.hoc_phi-COALESCE(SUM(pt.so_tien),0)>0
    ORDER BY con_no DESC`);
  res.json(r.rows);
}));

module.exports=router;
