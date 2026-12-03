#!/usr/bin/env node

require('dotenv').config({ path: require('node:path').resolve(__dirname, '..', '.env') });

const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const { Client } = require('pg');

const MIGRATIONS_DIR = path.resolve(__dirname, '..', '..', 'database', 'migrations');
const MIGRATION_NAME = /^\d{3}_[a-z0-9_]+\.sql$/;
const ADVISORY_LOCK_NAMESPACE = 1937076841;
const ADVISORY_LOCK_ID = 1;

function getDatabaseConfig() {
  const required = ['DB_HOST', 'DB_NAME', 'DB_USER', 'DB_PASSWORD'];
  const missing = required.filter((key) => !process.env[key]);
  if (missing.length > 0) {
    throw new Error(`Missing required database configuration: ${missing.join(', ')}`);
  }

  const sslEnabled = process.env.DB_SSL === 'true';
  const ssl = sslEnabled
    ? {
        rejectUnauthorized: true,
        ...(process.env.DB_SSL_CA ? { ca: process.env.DB_SSL_CA } : {}),
      }
    : false;

  return {
    host: process.env.DB_HOST,
    port: Number.parseInt(process.env.DB_PORT || '5432', 10),
    database: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    connectionTimeoutMillis: Number.parseInt(
      process.env.DB_CONNECTION_TIMEOUT || '10000',
      10,
    ),
    ssl,
  };
}

function readMigrations() {
  if (!fs.existsSync(MIGRATIONS_DIR)) {
    throw new Error(`Migration directory does not exist: ${MIGRATIONS_DIR}`);
  }

  return fs.readdirSync(MIGRATIONS_DIR)
    .filter((file) => file.endsWith('.sql'))
    .sort((left, right) => left.localeCompare(right))
    .map((file) => {
      if (!MIGRATION_NAME.test(file)) {
        throw new Error(`Invalid migration filename: ${file}`);
      }
      const sql = fs.readFileSync(path.join(MIGRATIONS_DIR, file), 'utf8');
      return {
        name: file,
        sql,
        checksum: crypto.createHash('sha256').update(sql).digest('hex'),
      };
    });
}

async function ensureMigrationTable(client) {
  await client.query(`
    CREATE TABLE IF NOT EXISTS public.countypay_schema_migrations (
      version VARCHAR(255) PRIMARY KEY,
      checksum CHAR(64) NOT NULL,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
    )
  `);
}

async function getAppliedMigrations(client) {
  const result = await client.query(
    'SELECT version, checksum, applied_at FROM public.countypay_schema_migrations ORDER BY version',
  );
  return new Map(result.rows.map((row) => [row.version, row]));
}

function validateAppliedHistory(migrations, applied) {
  const knownFiles = new Set(migrations.map((migration) => migration.name));
  const unknownApplied = [...applied.keys()].filter((version) => !knownFiles.has(version));
  if (unknownApplied.length > 0) {
    throw new Error(`Migration ledger contains files missing from disk: ${unknownApplied.join(', ')}`);
  }

  let pendingSeen = false;
  for (const migration of migrations) {
    const entry = applied.get(migration.name);
    if (!entry) {
      pendingSeen = true;
      continue;
    }
    if (pendingSeen) {
      throw new Error(`Migration history has a gap before ${migration.name}`);
    }
    if (entry.checksum !== migration.checksum) {
      throw new Error(`Applied migration changed on disk: ${migration.name}. Add a new migration instead.`);
    }
  }
}

async function printStatus(client, migrations) {
  const applied = await getAppliedMigrations(client);
  validateAppliedHistory(migrations, applied);
  for (const migration of migrations) {
    const entry = applied.get(migration.name);
    if (!entry) {
      process.stdout.write(`PENDING  ${migration.name}\n`);
      continue;
    }
    process.stdout.write(`APPLIED  ${migration.name}  ${entry.applied_at.toISOString()}\n`);
  }
}

async function baseline(client, migrations, filename) {
  const targetIndex = migrations.findIndex((migration) => migration.name === filename);
  if (targetIndex < 0) {
    throw new Error(`Unknown baseline migration: ${filename}`);
  }

  const applied = await getAppliedMigrations(client);
  if (applied.size > 0) {
    throw new Error('Baseline can only be set when the migration ledger is empty');
  }

  process.stderr.write(
    `Baseline records ${targetIndex + 1} migration(s) as already applied; verify the database schema manually before continuing.\n`,
  );
  await client.query('BEGIN');
  try {
    for (const migration of migrations.slice(0, targetIndex + 1)) {
      await client.query(
        'INSERT INTO public.countypay_schema_migrations (version, checksum) VALUES ($1, $2)',
        [migration.name, migration.checksum],
      );
    }
    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  }
}

async function applyMigrations(client, migrations) {
  const applied = await getAppliedMigrations(client);
  validateAppliedHistory(migrations, applied);

  for (const migration of migrations) {
    const previous = applied.get(migration.name);
    if (previous) {
      continue;
    }

    process.stdout.write(`Applying ${migration.name}...\n`);
    await client.query('BEGIN');
    try {
      await client.query(migration.sql);
      await client.query(
        'INSERT INTO public.countypay_schema_migrations (version, checksum) VALUES ($1, $2)',
        [migration.name, migration.checksum],
      );
      await client.query('COMMIT');
      applied.set(migration.name, { version: migration.name, checksum: migration.checksum });
      process.stdout.write(`Applied ${migration.name}\n`);
    } catch (error) {
      await client.query('ROLLBACK');
      throw new Error(`Migration failed: ${migration.name}: ${error.message}`);
    }
  }
}

async function main() {
  const args = process.argv.slice(2);
  const statusOnly = args.includes('--status');
  const baselineArg = args.find((arg) => arg.startsWith('--baseline='));
  const unknownArgs = args.filter(
    (arg) => arg !== '--status' && !arg.startsWith('--baseline='),
  );
  if (unknownArgs.length > 0 || (statusOnly && baselineArg)) {
    throw new Error('Usage: node scripts/migrate.js [--status | --baseline=<migration-filename>]');
  }

  const migrations = readMigrations();
  const client = new Client(getDatabaseConfig());
  await client.connect();

  try {
    await client.query(`SELECT pg_advisory_lock(${ADVISORY_LOCK_NAMESPACE}, ${ADVISORY_LOCK_ID})`);

    if (statusOnly) {
      const ledgerExists = await client.query(
        "SELECT to_regclass('public.countypay_schema_migrations') IS NOT NULL AS present",
      );
      if (!ledgerExists.rows[0].present) {
        for (const migration of migrations) {
          process.stdout.write(`PENDING  ${migration.name}\n`);
        }
      } else {
        await printStatus(client, migrations);
      }
      return;
    }

    await ensureMigrationTable(client);

    if (baselineArg) {
      await baseline(client, migrations, baselineArg.slice('--baseline='.length));
    }

    await applyMigrations(client, migrations);
  } finally {
    await client.query(`SELECT pg_advisory_unlock(${ADVISORY_LOCK_NAMESPACE}, ${ADVISORY_LOCK_ID})`);
    await client.end();
  }
}

main().catch((error) => {
  process.stderr.write(`${error.message}\n`);
  process.exitCode = 1;
});
