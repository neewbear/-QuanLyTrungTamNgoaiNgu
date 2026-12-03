/**
 * Bo test health check va xu ly route khong ton tai.
 *
 * Yeu cau: API dang chay (mac dinh http://localhost:3000).
 * Chay:
 *   node scripts/test-health.js
 *   $env:API_BASE_URL="https://ten-service.onrender.com"; node scripts/test-health.js
 */
const BASE_URL = process.env.API_BASE_URL || 'http://localhost:3000';

const results = [];

function check(name, condition, detail) {
  results.push({ name, ok: Boolean(condition), detail });
  console.log(`${condition ? 'PASS' : 'FAIL'}  ${name}${detail ? ' - ' + detail : ''}`);
}

async function main() {
  console.log(`=== Test health check va 404 (${BASE_URL}) ===\n`);

  // 1. Health check tra 200 va status ok
  const startedAt = Date.now();
  const health = await fetch(`${BASE_URL}/health`);
  const elapsed = Date.now() - startedAt;
  const healthBody = await health.json();

  check('GET /health tra 200', health.status === 200, `status=${health.status}`);
  check('GET /health co status ok', healthBody.status === 'ok', `status=${healthBody.status}`);
  check('GET /health dung ten service',
    healthBody.service === 'trung-tam-ngoai-ngu-backend',
    `service=${healthBody.service}`);
  check('GET /health phan hoi duoi 5 giay', elapsed < 5000, `${elapsed}ms`);
  check('GET /health tra JSON',
    (health.headers.get('content-type') || '').includes('application/json'),
    health.headers.get('content-type'));

  // 2. Route khong ton tai tra 404 JSON (goi voi Accept: application/json de
  // khong bi Flutter Web SPA fallback tra index.html).
  const notFound = await fetch(`${BASE_URL}/khong-ton-tai`, {
    headers: { Accept: 'application/json' }
  });
  check('Route la tra 404', notFound.status === 404, `status=${notFound.status}`);
  let notFoundBody = null;
  try {
    notFoundBody = await notFound.json();
  } catch {
    // ignore
  }
  check('Route la tra JSON co message', Boolean(notFoundBody?.message));

  // 3. Goi sai method tren /health cung phai tra 404
  const wrongMethod = await fetch(`${BASE_URL}/health`, { method: 'POST' });
  check('POST /health tra 404', wrongMethod.status === 404, `status=${wrongMethod.status}`);

  // 4. CORS: response co header Access-Control-Allow-Origin
  const withOrigin = await fetch(`${BASE_URL}/health`, {
    headers: { Origin: 'http://localhost:8080' }
  });
  check('CORS tra Access-Control-Allow-Origin',
    Boolean(withOrigin.headers.get('access-control-allow-origin')));

  const failed = results.filter((r) => !r.ok).length;
  console.log(`\n=== Ket qua: ${results.length - failed}/${results.length} dat ===`);
  if (failed) {
    console.error(`${failed} test that bai.`);
    process.exit(1);
  }
  console.log('Tat ca test health check va 404 deu dat.');
}

main().catch((err) => {
  console.error('Khong chay duoc test:', err.message);
  process.exit(1);
});
