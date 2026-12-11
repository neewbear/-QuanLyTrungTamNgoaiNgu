/*
 * Tao san thu muc du lieu PGlite (schema + seed + 4 tai khoan demo)
 * de dong goi vao pglite-data.tar.gz cho ban deploy Render.
 *
 * Chay: npm run build:pglite-data
 */
const fs = require('node:fs');
const path = require('node:path');
const { PGlite } = require('@electric-sql/pglite');
const { seedDemoUsers } = require('../src/config/demoUsers');

const root = path.join(__dirname, '..');
const dir = path.join(root, 'pglite-data');

(async () => {
  fs.rmSync(dir, { recursive: true, force: true });
  const p = new PGlite(dir, {
    parsers: { 1082: (v) => v },
    relaxedDurability: true,
    postgresqlconf: [
      'shared_buffers=2MB',
      'max_connections=2',
      'work_mem=512kB',
      'maintenance_work_mem=4MB',
      'temp_buffers=1MB',
      'wal_buffers=256kB',
      'max_parallel_workers=0'
    ]
  });
  await p.waitReady;
  await p.exec(fs.readFileSync(path.join(root, 'schema.sql'), 'utf8'));
  await p.exec(fs.readFileSync(path.join(root, 'seed.sql'), 'utf8'));
  await p.query('BEGIN');
  const ids = await seedDemoUsers({ query: (t, params) => p.query(t, params), release() {} });
  await p.query('COMMIT');
  await p.query('CHECKPOINT');
  await p.close();
  console.log('Da tao', dir, ids);
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
