const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.post('/', authenticate, authorize('ADMIN','STAFF','TEACHER'), asyncHandler(async(req,res)=>{
  const {hoc_vien_id,lop_id,dau_diem_id,diem_so,cong_bo=false}=req.body;
  if(!hoc_vien_id || !lop_id || !dau_diem_id || diem_so===undefined)
    return res.status(400).json({message:'Thieu thong tin diem'});
  const n=Number(diem_so);
  if(!Number.isFinite(n) || n<0 || n>10) return res.status(400).json({message:'Diem phai tu 0 den 10'});
  const r=await db.query(`
    INSERT INTO diem(hoc_vien_id,lop_id,dau_diem_id,diem_so,cong_bo)
    VALUES($1,$2,$3,$4,$5)
    ON CONFLICT(hoc_vien_id,lop_id,dau_diem_id)
    DO UPDATE SET diem_so=EXCLUDED.diem_so,cong_bo=EXCLUDED.cong_bo,updated_at=NOW()
    RETURNING *`,[hoc_vien_id,lop_id,dau_diem_id,n,cong_bo]);
  res.status(201).json(r.rows[0]);
}));

router.get('/hoc-vien/:id/bang-diem',authenticate,asyncHandler(async(req,res)=>{
  const {lop}=req.query;
  const params=[req.params.id];
  let filter='';
  if(lop){params.push(lop);filter=' AND d.lop_id=$2';}
  const r=await db.query(`
    SELECT d.hoc_vien_id,d.lop_id,dd.ten AS dau_diem,dd.he_so,d.diem_so,d.cong_bo
    FROM diem d JOIN dau_diem dd ON dd.id=d.dau_diem_id
    WHERE d.hoc_vien_id=$1 ${filter}
    ORDER BY d.lop_id,dd.id`,params);
  res.json(r.rows);
}));

module.exports=router;
