const { Pool, types } = require('pg');

// Tra DATE ve chuoi YYYY-MM-DD thay vi JS Date (tranh lech mui gio khi JSON hoa)
types.setTypeParser(1082, (value) => value);

/**
 * Che do mac dinh: PostgreSQL that (Supabase/Render/Neon...).
 * Che do demo: USE_PGLITE=true dung PGlite (PostgreSQL chay trong Node),
 * tu nap schema.sql + seed.sql + 4 tai khoan demo. Dung cho link preview
 * khong can cau hinh Supabase, KHONG thay the CSDL that khi cham bai.
 */
function createPostgresAdapter() {
  if (!process.env.DATABASE_URL) {
    throw new Error('Thieu DATABASE_URL trong file .env');
  }

  const pool = new Pool({
    connectionString: process.env.DATABASE_URL,
    ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false,
    max: 10,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 10000
  });

  pool.on('error', (err) => console.error('PostgreSQL pool error:', err.message));

  return {
    query: (text, params) => pool.query(text, params),
    connect: () => pool.connect(),
    pool
  };
}

function createPgliteAdapter() {
  const fs = require('node:fs');
  const path = require('node:path');
  const { PGlite } = require('@electric-sql/pglite');
  const { seedDemoUsers } = require('./demoUsers');

  const root = path.join(__dirname, '..', '..');
  const pglite = new PGlite({ parsers: { 1082: (value) => value } });

  const ready = (async () => {
    await pglite.waitReady;
    const schema = fs.readFileSync(path.join(root, 'schema.sql'), 'utf8');
    const seed = fs.readFileSync(path.join(root, 'seed.sql'), 'utf8');
    await pglite.exec(schema);
    await pglite.exec(seed);

    const client = {
      query: (text, params) => pglite.query(text, params),
      release: () => {}
    };
    await pglite.query('BEGIN');
    try {
      const ids = await seedDemoUsers(client);
      await pglite.query('COMMIT');
      console.log('PGlite demo ready:', ids);
    } catch (err) {
      await pglite.query('ROLLBACK');
      throw err;
    }
  })();

  const withReady = async (fn) => {
    await ready;
    return fn();
  };

  return {
    ready,
    query: (text, params) => withReady(() => pglite.query(text, params)),
    connect: () => withReady(() => ({
      query: (text, params) => pglite.query(text, params),
      release: () => {}
    })),
    pool: {
      end: async () => {
        await ready;
        await pglite.close();
      }
    }
  };
}

module.exports = process.env.USE_PGLITE === 'true'
  ? createPgliteAdapter()
  : createPostgresAdapter();
