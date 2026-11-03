const router=require('express').Router();
const db=require('../config/db');
const {authenticate,authorize}=require('../middleware/auth');
const asyncHandler=require('../utils/asyncHandler');

router.get('/chuyen-can',authenticate,authorize('ADMIN','STAFF','TEACHER'),asyncHandler(async(req,res)=>{
  const {tu,den}=req.query;
  const params=[];
  let dateFilter='';
  if(tu){params.push(tu);dateFilter+=` AND bh.ngay >= $${params.length}`;}
  if(den){params.push(den);dateFilter+=` AND bh.ngay <= $${params.length}`;}
  const r=await db.query(`
    SELECT lh.id AS lop_id,lh.ma_lop,
      COUNT(dd.id) FILTER(WHERE dd.trang_thai IN ('CO_MAT','DI_TRE'))::int AS co_mat_va_di_tre,
      COUNT(dd.id)::int AS tong_luot,
      ROUND(100.0*COUNT(dd.id) FILTER(WHERE dd.trang_thai IN ('CO_MAT','DI_TRE'))/
        NULLIF(COUNT(dd.id),0),2) AS ty_le_chuyen_can
    FROM lop_hoc lh JOIN buoi_hoc bh ON bh.lop_id=lh.id
    LEFT JOIN diem_danh dd ON dd.buoi_hoc_id=bh.id
    WHERE 1=1 ${dateFilter}
    GROUP BY lh.id,lh.ma_lop ORDER BY lh.ma_lop`,params);
  res.json(r.rows);
}));

module.exports=router;
