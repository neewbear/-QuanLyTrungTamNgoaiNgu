/**
 * Gioi han so lan dang nhap sai theo IP + ten dang nhap.
 * Mac dinh: 10 lan / 15 phut. Cau hinh qua LOGIN_RATE_MAX va
 * LOGIN_RATE_WINDOW_MS trong file .env.
 */
const WINDOW_MS = Number(process.env.LOGIN_RATE_WINDOW_MS) || 15 * 60 * 1000;
const MAX_ATTEMPTS = Number(process.env.LOGIN_RATE_MAX) || 10;

const attempts = new Map();

function keyOf(req) {
  const username = String(req.body?.ten_dang_nhap || req.body?.email || '')
    .trim()
    .toLowerCase();
  return `${req.ip || 'unknown'}|${username}`;
}

function getEntry(key) {
  const now = Date.now();
  let entry = attempts.get(key);
  if (!entry || now - entry.startedAt >= WINDOW_MS) {
    entry = { count: 0, startedAt: now };
    attempts.set(key, entry);
  }
  return entry;
}

function loginRateLimit(req, res, next) {
  const entry = getEntry(keyOf(req));
  if (entry.count >= MAX_ATTEMPTS) {
    const retryAfter = Math.ceil((entry.startedAt + WINDOW_MS - Date.now()) / 1000);
    res.set('Retry-After', String(retryAfter));
    return res.status(429).json({
      message: `Dang nhap sai qua nhieu lan. Vui long thu lai sau ${Math.ceil(retryAfter / 60)} phut.`
    });
  }
  next();
}

function recordFailedLogin(req) {
  getEntry(keyOf(req)).count += 1;
}

function clearLoginAttempts(req) {
  attempts.delete(keyOf(req));
}

function resetAll() {
  attempts.clear();
}

module.exports = {
  loginRateLimit,
  recordFailedLogin,
  clearLoginAttempts,
  resetAll,
  MAX_ATTEMPTS,
  WINDOW_MS
};
