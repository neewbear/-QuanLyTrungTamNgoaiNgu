/**
 * Kiem tra nhanh mot ban deploy cong khai (Render hoac Quick Tunnel):
 * health, trang Flutter Web, dang nhap admin, dashboard va 404 JSON.
 *
 * Chay:
 *   node scripts/check-public.js https://ten-service.onrender.com
 *   $env:API_BASE_URL="https://..."; node scripts/check-public.js
 */
const BASE_URL = (process.env.API_BASE_URL || process.argv[2] || 'http://localhost:3000')
  .replace(/\/+$/, '');

const results = [];

function check(name, ok, detail) {
  results.push({ name, ok: Boolean(ok), detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? ' - ' + detail : ''}`);
}

async function main() {
  console.log(`=== Kiem tra ban deploy: ${BASE_URL} ===\n`);

  const started = Date.now();
  const health = await fetch(`${BASE_URL}/health`, { signal: AbortSignal.timeout(20000) });
  const healthTime = Date.now() - started;
  const healthBody = await health.json().catch(() => null);
  check('GET /health tra 200', health.status === 200, `status=${health.status}`);
  check('Health bao ok', healthBody?.status === 'ok', `status=${healthBody?.status}`);
  check('Health phan hoi duoi 10 giay', healthTime < 10000, `${healthTime}ms`);

  const page = await fetch(`${BASE_URL}/`, { headers: { Accept: 'text/html' } });
  const html = await page.text();
  check('Trang chu tra HTML', page.status === 200 &&
    (page.headers.get('content-type') || '').includes('text/html'),
    `status=${page.status}`);
  check('Trang chu la Flutter Web', /flutter|canvaskit|main\.dart\.js/i.test(html));

  const login = await fetch(`${BASE_URL}/auth/dang-nhap`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ ten_dang_nhap: 'admin', mat_khau: 'Admin@123' }),
    signal: AbortSignal.timeout(20000)
  });
  const loginBody = await login.json().catch(() => null);
  check('Dang nhap admin', login.status === 200 && Boolean(loginBody?.token),
    `status=${login.status}`);

  const token = loginBody?.token;
  if (token) {
    const dashboard = await fetch(`${BASE_URL}/dashboard`, {
      headers: { Authorization: `Bearer ${token}` },
      signal: AbortSignal.timeout(20000)
    });
    const data = await dashboard.json().catch(() => null);
    check('GET /dashboard bang token', dashboard.status === 200, `status=${dashboard.status}`);
    check('Dashboard co 250 hoc vien', data?.tong_hoc_vien === 250,
      `tong_hoc_vien=${data?.tong_hoc_vien}`);
  }

  const notFound = await fetch(`${BASE_URL}/khong-ton-tai`, {
    headers: { Accept: 'application/json' }
  });
  check('Route la tra 404 JSON', notFound.status === 404, `status=${notFound.status}`);

  const failed = results.filter((r) => !r.ok).length;
  console.log(`\n=== Ket qua: ${results.length - failed}/${results.length} dat ===`);
  if (failed) {
    console.error(`${failed} muc that bai.`);
    process.exit(1);
  }
  console.log('Ban deploy hoat dong day du.');
}

main().catch((err) => {
  console.error('Kiem tra that bai:', err.message);
  process.exit(1);
});
