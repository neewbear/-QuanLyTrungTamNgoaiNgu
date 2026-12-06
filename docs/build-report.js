/**
 * Xuất một file Markdown trong docs thành PDF bằng Edge headless (Puppeteer Core).
 * Chạy mặc định: cd docs && npm install && npm run build
 * Xuất tài liệu khác:
 *   node build-report.js PHAN_TICH_TUAN9.md PHAN_TICH_TUAN9.pdf "Tiêu đề tài liệu"
 */
const fs = require('fs');
const path = require('path');
const { marked } = require('marked');
const puppeteer = require('puppeteer-core');

const docsDir = __dirname;
const cliArgs = process.argv.slice(2).filter(a => !a.startsWith('--'));
const mdName = cliArgs[0] || 'BAO_CAO.md';
const pdfName = cliArgs[1] || mdName.replace(/\.md$/i, '.pdf');
const htmlName = `.${pdfName.replace(/\.pdf$/i, '')}.html`;
const docTitle = cliArgs[2] || 'Báo cáo đồ án INT4211 – Nhóm Sào La';
const mdPath = path.join(docsDir, mdName);
const htmlPath = path.join(docsDir, htmlName);
const pdfPath = path.join(docsDir, pdfName);

const EDGE_PATHS = [
  'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',
  'C:\\Program Files\\Microsoft\\Edge\\Application\\msedge.exe',
  '/usr/bin/microsoft-edge',
  '/usr/bin/google-chrome',
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
];
const edge = EDGE_PATHS.find(p => fs.existsSync(p));
if (!edge) {
  console.error('Không tìm thấy Edge/Chrome. Cài Edge hoặc sửa EDGE_PATHS trong build-report.js');
  process.exit(1);
}

const renderer = {
  image(token) {
    const href = token.href || '';
    const wide = /erd\.svg|usecase\.svg/i.test(href);
    const alt = (token.text || '').replace(/"/g, '&quot;');
    const img = `<img src="${href}" alt="${alt}" class="${wide ? 'diagram' : 'shot'}">`;
    if (wide) return `<div class="landscape">${img}</div>`;
    return img;
  }
};

marked.use({ gfm: true, renderer });

const md = fs.readFileSync(mdPath, 'utf8');
const body = marked.parse(md);

const html = `<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>${docTitle}</title>
<style>
  @page {
    size: A4 portrait;
    margin: 18mm 16mm 16mm 18mm;
  }
  @page landscape {
    size: A4 landscape;
    margin: 10mm 12mm;
  }
  * { box-sizing: border-box; }
  body {
    font-family: "Segoe UI", "Helvetica Neue", Arial, sans-serif;
    font-size: 10.5pt;
    line-height: 1.55;
    color: #1e293b;
    margin: 0;
    text-align: justify;
  }
  h1, h2, h3, h4 { color: #0f2a4a; line-height: 1.25; page-break-after: avoid; }
  h1 {
    font-size: 20pt;
    margin: 0 0 10pt;
    padding-bottom: 6pt;
    border-bottom: 3px solid #1e40af;
    page-break-before: always;
    text-align: left;
  }
  h1:first-of-type { page-break-before: avoid; border-bottom: none; font-size: 26pt; margin-top: 32mm; }
  h2 { font-size: 14pt; margin: 16pt 0 6pt; color: #1e3a8a; }
  h3 { font-size: 12pt; margin: 12pt 0 4pt; color: #334155; }
  p { margin: 0 0 7pt; orphans: 3; widows: 3; }
  ul, ol { margin: 0 0 8pt 18pt; padding: 0; }
  li { margin: 0 0 3pt; }
  strong { color: #0f172a; }
  hr { border: none; border-top: 1px solid #cbd5e1; margin: 14pt 0; }
  blockquote {
    margin: 8pt 0; padding: 7pt 10pt;
    background: #eff6ff; border-left: 4px solid #2563eb; color: #1e3a8a;
    page-break-inside: avoid;
  }
  code {
    font-family: "Cascadia Mono", Consolas, monospace;
    font-size: 8.8pt; background: #f1f5f9; padding: 1pt 3pt; border-radius: 3px;
  }
  pre {
    background: #0f172a; color: #e2e8f0;
    padding: 8pt 10pt; border-radius: 6px;
    font-size: 8.3pt; line-height: 1.4;
    white-space: pre-wrap; overflow-wrap: anywhere;
    page-break-inside: avoid; margin: 6pt 0 10pt;
  }
  pre code { background: none; color: inherit; padding: 0; font-size: inherit; }
  table {
    width: 100%; border-collapse: collapse;
    margin: 6pt 0 10pt; font-size: 8.8pt; line-height: 1.35;
    page-break-inside: auto;
  }
  thead { display: table-header-group; }
  th {
    background: #1e3a8a; color: #fff; font-weight: 600;
    text-align: left; padding: 4pt 5pt; border: 1px solid #1e3a8a;
  }
  td { padding: 3.5pt 5pt; border: 1px solid #cbd5e1; vertical-align: top; }
  tbody tr:nth-child(even) { background: #f8fafc; }
  tr { page-break-inside: avoid; }
  img { display: block; margin: 8pt auto 10pt; }
  img.shot {
    max-width: 68%; max-height: 105mm; width: auto; height: auto;
    border: 1px solid #cbd5e1; border-radius: 6px;
    page-break-inside: avoid;
  }
  img.diagram { width: 100%; height: auto; margin: 0; }
  .landscape { page: landscape; page-break-before: always; page-break-after: always; }
  .landscape + * { page-break-before: always; }
  a { color: #1d4ed8; text-decoration: none; }
  em { color: #475569; }
  @media print {
    a { color: #1e293b; }
  }
</style>
</head>
<body>
${body}
</body>
</html>`;

fs.writeFileSync(htmlPath, html, 'utf8');

(async () => {
  const browser = await puppeteer.launch({
    executablePath: edge,
    headless: 'new',
    args: ['--no-sandbox', '--disable-gpu', '--font-render-hinting=none']
  });
  try {
    const page = await browser.newPage();
    await page.goto('file:///' + htmlPath.replace(/\\/g, '/'), { waitUntil: 'networkidle0', timeout: 120000 });
    await page.evaluate(() => document.fonts.ready);

    await page.pdf({
      path: pdfPath,
      format: 'A4',
      printBackground: true,
      preferCSSPageSize: true,
      displayHeaderFooter: true,
      headerTemplate: '<div></div>',
      footerTemplate: `<div style="width:100%; font-family:Segoe UI, Arial, sans-serif; font-size:8px; color:#64748b; padding:0 16mm; display:flex; justify-content:space-between;">
        <span>INT4211 – Đề tài 20 · Nhóm Sào La</span>
        <span>Trang <span class="pageNumber"></span> / <span class="totalPages"></span></span>
      </div>`,
      margin: { top: '18mm', bottom: '16mm', left: '18mm', right: '16mm' }
    });
  } finally {
    await browser.close();
  }

  const size = fs.statSync(pdfPath).size;
  console.log(`Đã tạo ${pdfPath} (${(size / 1024 / 1024).toFixed(2)} MB)`);
})().catch(err => {
  console.error(err);
  process.exit(1);
});
