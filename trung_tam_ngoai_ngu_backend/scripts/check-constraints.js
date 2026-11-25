/**
 * Kiem tra toan ven khoa ngoai: tim ban ghi con tro toi ban ghi cha
 * khong ton tai (orphan row) tren tat ca FK trong schema public.
 *
 * Chay: npm run check-constraints
 */
require('dotenv').config();
const db = require('../src/config/db');

const FK_QUERY = `
  SELECT con.conname AS constraint_name,
         child.relname AS child_table,
         parent.relname AS parent_table,
         a.attname AS child_column,
         pa.attname AS parent_column
  FROM pg_constraint con
  JOIN pg_class child ON child.oid = con.conrelid
  JOIN pg_class parent ON parent.oid = con.confrelid
  JOIN pg_namespace n ON n.oid = child.relnamespace
  JOIN LATERAL unnest(con.conkey) WITH ORDINALITY AS ck(attnum, ord) ON true
  JOIN LATERAL unnest(con.confkey) WITH ORDINALITY AS pk(attnum, ord) ON pk.ord = ck.ord
  JOIN pg_attribute a ON a.attrelid = con.conrelid AND a.attnum = ck.attnum
  JOIN pg_attribute pa ON pa.attrelid = con.confrelid AND pa.attnum = pk.attnum
  WHERE con.contype = 'f' AND n.nspname = 'public'
  ORDER BY child.relname, con.conname
`;

(async () => {
  console.log('=== Kiem tra khoa ngoai ===');
  const fks = await db.query(FK_QUERY);
  let failed = 0;

  for (const fk of fks.rows) {
    const sql = `
      SELECT COUNT(*)::int AS n
      FROM "${fk.child_table}" c
      LEFT JOIN "${fk.parent_table}" p
        ON c."${fk.child_column}" = p."${fk.parent_column}"
      WHERE c."${fk.child_column}" IS NOT NULL
        AND p."${fk.parent_column}" IS NULL
    `;
    const result = await db.query(sql);
    const orphans = result.rows[0].n;
    if (orphans > 0) failed++;
    console.log(
      `${fk.constraint_name.padEnd(28)} ${fk.child_table}.${fk.child_column} -> ` +
      `${fk.parent_table}.${fk.parent_column}: ${orphans === 0 ? 'OK' : orphans + ' ban ghi loi'}`
    );
  }

  console.log(`\nTong so khoa ngoai: ${fks.rowCount}`);
  await db.pool.end();

  if (failed) {
    console.error(`That bai: ${failed} khoa ngoai co ban ghi mo coi.`);
    process.exit(1);
  }
  console.log('Tat ca khoa ngoai deu toan ven.');
})().catch(async (err) => {
  console.error('Kiem tra khoa ngoai that bai:', err.message);
  try {
    await db.pool.end();
  } catch (_) {
    // ignore
  }
  process.exit(1);
});
