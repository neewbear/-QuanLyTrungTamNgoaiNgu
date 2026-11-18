/**
 * Doc va kiem tra bien moi truong tap trung cho backend.
 *
 * - PostgreSQL that (Supabase/Render): bat buoc DATABASE_URL va JWT_SECRET.
 * - PGlite demo (USE_PGLITE=true): khong can DATABASE_URL; neu chua co
 *   JWT_SECRET thi dung secret tam de chay demo tren may cuc bo.
 */
function readBoolean(value, fallback = false) {
  if (value === undefined || value === '') return fallback;
  return value === 'true' || value === '1';
}

const isPglite = process.env.USE_PGLITE === 'true';

function required(name) {
  const value = process.env[name];
  if (!value) throw new Error(`Thieu bien moi truong bat buoc: ${name}`);
  return value;
}

const jwtSecret = process.env.JWT_SECRET
  || (isPglite ? 'saola-pglite-demo-secret' : required('JWT_SECRET'));

if (jwtSecret.length < 16) {
  throw new Error('JWT_SECRET phai dai it nhat 16 ky tu');
}

const rawCorsOrigins = (process.env.CORS_ORIGINS || '').trim();
const corsOrigins = rawCorsOrigins && rawCorsOrigins !== '*'
  ? rawCorsOrigins.split(',').map((origin) => origin.trim()).filter(Boolean)
  : [];

module.exports = {
  isPglite,
  nodeEnv: process.env.NODE_ENV || 'development',
  port: Number(process.env.PORT) || 3000,
  jwtSecret,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '8h',
  databaseUrl: isPglite ? null : required('DATABASE_URL'),
  dbSsl: readBoolean(process.env.DB_SSL),
  logRequests: readBoolean(process.env.LOG_REQUESTS, true),
  corsOrigins
};
