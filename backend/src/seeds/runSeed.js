#!/usr/bin/env node

require('dotenv').config({ path: require('node:path').resolve(__dirname, '../../.env') });

const fs = require('node:fs');
const path = require('node:path');
const { Pool } = require('pg');

const SEED_FILES = ['counties_wards.sql', 'default_services.sql'];
const RESET_CONFIRMATION = '--confirm-reset';

const getPool = () => {
  const missing = ['DB_HOST', 'DB_PORT', 'DB_NAME', 'DB_USER', 'DB_PASSWORD']
    .filter((key) => !process.env[key]?.trim());
  if (missing.length) throw new Error(`Missing required database configuration: ${missing.join(', ')}`);

  const environment = process.env.NODE_ENV || 'development';
  const databaseName = process.env.DB_NAME;
  if (!['development', 'test'].includes(environment)
      || !/(^|[_-])(dev|development|test|local)([_-]|$)/i.test(databaseName)) {
    throw new Error('Seed scripts are restricted to databases whose name clearly marks them as development, test, or local.');
  }

  const port = Number(process.env.DB_PORT);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('DB_PORT must be an integer between 1 and 65535');
  }
  if (process.env.DB_SSL !== undefined && !['true', 'false'].includes(process.env.DB_SSL)) {
    throw new Error('DB_SSL must be true or false');
  }

  return new Pool({
    host: process.env.DB_HOST,
    port,
    database: databaseName,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    ssl: process.env.DB_SSL === 'true'
      ? { rejectUnauthorized: true, ...(process.env.DB_SSL_CA ? { ca: process.env.DB_SSL_CA } : {}) }
      : false,
    max: 3,
    connectionTimeoutMillis: 10000,
  });
};

const clearData = async (pool) => {
  if (!process.argv.includes('--reset')) return;
  if (!process.argv.includes(RESET_CONFIRMATION)) {
    throw new Error(`Reset requires both --reset and ${RESET_CONFIRMATION}`);
  }
  await pool.query('TRUNCATE users, revenue_services, wards, counties CASCADE');
  process.stdout.write('Development database cleared.\n');
};

const main = async () => {
  if (process.argv.includes('--help') || process.argv.includes('-h')) {
    process.stdout.write([
      'Usage: node src/seeds/runSeed.js [--only=counties|services] [--reset --confirm-reset]',
      'Seeds only development/test databases named with dev, development, test, or local.',
      'User accounts are never seeded; create a controlled administrator with npm run admin:bootstrap.',
      '',
    ].join('\n'));
    return;
  }

  const onlyArg = process.argv.find((arg) => arg.startsWith('--only='));
  const onlyValue = onlyArg?.slice('--only='.length);
  const onlyFile = onlyValue === 'counties'
    ? 'counties_wards.sql'
    : onlyValue === 'services'
      ? 'default_services.sql'
      : null;
  if (onlyArg && !onlyFile) throw new Error('--only must be counties or services');
  if (process.argv.some((arg) => arg.startsWith('--only=users'))) {
    throw new Error('Default test users are disabled. Use the controlled administrator bootstrap command.');
  }

  const pool = getPool();
  try {
    await pool.query('SELECT 1');
    await clearData(pool);
    const files = onlyFile ? [onlyFile] : SEED_FILES;
    for (const filename of files) {
      const filepath = path.join(__dirname, filename);
      const sql = fs.readFileSync(filepath, 'utf8');
      await pool.query(sql);
      process.stdout.write(`Seeded ${filename}.\n`);
    }

    const counts = await pool.query(`
      SELECT
        (SELECT COUNT(*)::integer FROM counties) AS counties,
        (SELECT COUNT(*)::integer FROM wards) AS wards,
        (SELECT COUNT(*)::integer FROM revenue_services) AS revenue_services,
        (SELECT COUNT(*)::integer FROM users) AS users
    `);
    process.stdout.write(`${JSON.stringify(counts.rows[0])}\n`);
  } finally {
    await pool.end();
  }
};

main().catch((error) => {
  process.stderr.write(`Development seed failed: ${error.message}\n`);
  process.exitCode = 1;
});
