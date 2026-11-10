require('dotenv').config();
const db = require('../src/config/db');

/**
 * Migration an toan cho DB that (PascalCase) dang co du lieu.
 * Chi bo sung cot/thuoc tinh con thieu, khong xoa hay tao lai bang.
 *
 * Chay: npm run migrate
 */
async function main() {
  const client = await db.connect();
  try {
    await client.query('BEGIN');

    // 1. Diem.CongBo: danh dau diem da cong bo cho hoc vien/phu huynh.
    await client.query(`
      DO $$
      BEGIN
        IF NOT EXISTS (
          SELECT 1 FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = 'Diem' AND column_name = 'CongBo'
        ) THEN
          ALTER TABLE public."Diem" ADD COLUMN "CongBo" boolean NOT NULL DEFAULT false;
          -- Du lieu diem cu duoc coi la da cong bo de client nhin thay ngay.
          UPDATE public."Diem" SET "CongBo" = TRUE;
        END IF;
      END $$;
    `);

    // 2. HocVien.PhuHuynhNguoiDungId: lien ket tai khoan phu huynh voi hoc vien.
    await client.query(`
      DO $$
      BEGIN
        IF NOT EXISTS (
          SELECT 1 FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = 'HocVien' AND column_name = 'PhuHuynhNguoiDungId'
        ) THEN
          ALTER TABLE public."HocVien" ADD COLUMN "PhuHuynhNguoiDungId" integer;
        END IF;
      END $$;
    `);

    await client.query(`
      DO $$
      BEGIN
        IF NOT EXISTS (
          SELECT 1 FROM pg_constraint WHERE conname = 'FK_HocVien_PhuHuynh'
        ) THEN
          ALTER TABLE public."HocVien"
            ADD CONSTRAINT "FK_HocVien_PhuHuynh"
            FOREIGN KEY ("PhuHuynhNguoiDungId")
            REFERENCES public."NguoiDung"("NguoiDungId");
        END IF;
      END $$;
    `);

    await client.query('COMMIT');
    console.log('Migration thanh cong:');
    console.log('  - "Diem"."CongBo"');
    console.log('  - "HocVien"."PhuHuynhNguoiDungId" + FK_HocVien_PhuHuynh');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
    await db.pool.end();
  }
}

main().catch((err) => {
  console.error('Migration that bai:', err.message);
  process.exit(1);
});
