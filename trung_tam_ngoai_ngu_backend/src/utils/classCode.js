/**
 * Quy uoc ma lop: <MA NGON NGU><BAC>-<STT>-<NAM KHAI GIANG>
 *   - Ma ngon ngu: ENG (Tieng Anh), CN (Tieng Trung), JP (Tieng Nhat),
 *     KR (Tieng Han), FR (Tieng Phap), IT (Tin hoc).
 *   - Bac: so thu tu khoa hoc trong cung mon hoc (1, 2, ...).
 *   - STT: so thu tu lop trong cung ngon ngu + bac, 2 chu so (01..99).
 *   - Nam khai giang: 4 chu so, trung voi nam cua ngay khai giang.
 * Vi du: ENG1-01-2026 (Tieng Anh giao tiep A1, lop 01, khai giang 2026).
 */
const SUBJECT_PREFIX = Object.freeze({
  'Tiếng Anh': 'ENG',
  'Tin học': 'IT',
  'Tiếng Nhật': 'JP',
  'Tiếng Hàn': 'KR',
  'Tiếng Trung': 'CN',
  'Tiếng Pháp': 'FR'
});

const PREFIXES = Object.values(SUBJECT_PREFIX);

// Dung chung cho JS va CHECK constraint trong schema.sql / migrate-db.js.
const CLASS_CODE_PATTERN = '^(ENG|CN|JP|KR|FR|IT)([1-9][0-9]?)-(0[1-9]|[1-9][0-9])-([0-9]{4})$';
const CLASS_CODE_REGEX = new RegExp(CLASS_CODE_PATTERN);
const CLASS_CODE_HINT = 'ENG1-01-2026';
const CLASS_CODE_RULE = '<MÃ NGÔN NGỮ><BẬC>-<STT>-<NĂM KHAI GIANG>';

function normalizeClassCode(value) {
  return String(value == null ? '' : value)
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '');
}

function parseClassCode(value) {
  const code = normalizeClassCode(value);
  const match = CLASS_CODE_REGEX.exec(code);
  if (!match) return null;
  return {
    code,
    prefix: match[1],
    level: Number(match[2]),
    sequence: match[3],
    year: Number(match[4])
  };
}

function prefixForSubject(tenMon) {
  return SUBJECT_PREFIX[String(tenMon || '').trim()] || null;
}

module.exports = {
  SUBJECT_PREFIX,
  PREFIXES,
  CLASS_CODE_PATTERN,
  CLASS_CODE_REGEX,
  CLASS_CODE_HINT,
  CLASS_CODE_RULE,
  normalizeClassCode,
  parseClassCode,
  prefixForSubject
};
