const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const { khoaHoc, conCho } = req.query;
  const params = [];
  let where = 'WHERE 1=1';
  if (khoaHoc) { params.push(khoaHoc); where += ` AND lh.khoa_hoc_id=$${params.length}`; }

  const sql = `
    SELECT lh.*, kh.ten AS ten_khoa_hoc, gv.ho_ten AS ten_giao_vien,
           ph.ten AS ten_phong,
           COUNT(gd.id) FILTER (WHERE gd.trang_thai='DANG_HOC')::int AS so_hoc_vien
    FROM lop_hoc lh
    JOIN khoa_hoc kh ON kh.id=lh.khoa_hoc_id
    JOIN giao_vien gv ON gv.id=lh.giao_vien_id
    JOIN phong_hoc ph ON ph.id=lh.phong_id
    LEFT JOIN ghi_danh gd ON gd.lop_id=lh.id
    ${where}
    GROUP BY lh.id, kh.ten, gv.ho_ten, ph.ten
    ORDER BY lh.khai_giang DESC`;
  const result = await db.query(sql, params);
  let rows = result.rows;
  if (conCho === 'true') rows = rows.filter(x => x.so_hoc_vien < x.si_so_toi_da);
  res.json(rows);
}));

async function saveClass(req, res, isUpdate) {
  const {
    khoa_hoc_id, ma_lop, giao_vien_id, phong_id, si_so_toi_da,
    khai_giang, be_giang, lich
  } = req.body;
  if (!khoa_hoc_id || !ma_lop || !giao_vien_id || !phong_id ||
      !si_so_toi_da || !khai_giang || !be_giang || !Array.isArray(lich) || lich.length === 0) {
    return res.status(400).json({ message: 'Thieu thong tin lop hoc hoac lich hoc' });
  }

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    // Khoa giao dich lich de tranh hai request dong thoi cung tao lich trung.
    await client.query('SELECT pg_advisory_xact_lock($1)', [20261120]);

    const classId = isUpdate ? Number(req.params.id) : null;
    if (isUpdate) {
      const exists = await client.query('SELECT id FROM lop_hoc WHERE id=$1 FOR UPDATE', [classId]);
      if (!exists.rowCount) {
        await client.query('ROLLBACK');
        return res.status(404).json({ message: 'Khong tim thay lop hoc' });
      }
    }

    for (const slot of lich) {
      const { thu_trong_tuan, gio_bat_dau, gio_ket_thuc } = slot;
      if (!Number.isInteger(Number(thu_trong_tuan)) ||
          Number(thu_trong_tuan) < 1 || Number(thu_trong_tuan) > 7 ||
          !gio_bat_dau || !gio_ket_thuc || gio_bat_dau >= gio_ket_thuc) {
        await client.query('ROLLBACK');
        return res.status(400).json({ message: 'Khung gio hoc khong hop le' });
      }

      const conflict = await client.query(`
        SELECT lh.id, lh.ma_lop, gv.ho_ten AS giao_vien, ph.ten AS phong,
               ll.thu_trong_tuan, ll.gio_bat_dau, ll.gio_ket_thuc
        FROM lich_lop ll
        JOIN lop_hoc lh ON lh.id=ll.lop_id
        JOIN giao_vien gv ON gv.id=lh.giao_vien_id
        JOIN phong_hoc ph ON ph.id=lh.phong_id
        WHERE ll.thu_trong_tuan=$1
          AND lh.trang_thai <> 'HUY'
          AND ($2::bigint = lh.giao_vien_id OR $3::bigint = lh.phong_id)
          AND ll.gio_bat_dau < $5::time
          AND ll.gio_ket_thuc > $4::time
          AND ($6::bigint IS NULL OR lh.id <> $6)
        LIMIT 1
      `, [thu_trong_tuan, giao_vien_id, phong_id, gio_bat_dau, gio_ket_thuc, classId]);

      if (conflict.rowCount) {
        await client.query('ROLLBACK');
        return res.status(409).json({
          message: 'Lich bi trung giao vien hoac phong hoc',
          conflict: conflict.rows[0]
        });
      }
    }

    let saved;
    if (isUpdate) {
      saved = await client.query(`
        UPDATE lop_hoc SET khoa_hoc_id=$1, ma_lop=$2, giao_vien_id=$3, phong_id=$4,
          si_so_toi_da=$5, khai_giang=$6, be_giang=$7
        WHERE id=$8 RETURNING *`,
      [khoa_hoc_id, ma_lop, giao_vien_id, phong_id, si_so_toi_da, khai_giang, be_giang, classId]);
      await client.query('DELETE FROM lich_lop WHERE lop_id=$1', [classId]);
    } else {
      saved = await client.query(`
        INSERT INTO lop_hoc(khoa_hoc_id,ma_lop,giao_vien_id,phong_id,si_so_toi_da,khai_giang,be_giang)
        VALUES($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
      [khoa_hoc_id, ma_lop, giao_vien_id, phong_id, si_so_toi_da, khai_giang, be_giang]);
    }

    const id = saved.rows[0].id;
    for (const slot of lich) {
      await client.query(`
        INSERT INTO lich_lop(lop_id,thu_trong_tuan,gio_bat_dau,gio_ket_thuc)
        VALUES($1,$2,$3,$4)`,
      [id, slot.thu_trong_tuan, slot.gio_bat_dau, slot.gio_ket_thuc]);
    }

    await client.query('COMMIT');
    return res.status(isUpdate ? 200 : 201).json({ message: 'Luu lop hoc thanh cong', data: saved.rows[0] });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

router.post('/', authenticate, authorize('ADMIN','STAFF'), asyncHandler((req,res) => saveClass(req,res,false)));
router.put('/:id', authenticate, authorize('ADMIN','STAFF'), asyncHandler((req,res) => saveClass(req,res,true)));

module.exports = router;
