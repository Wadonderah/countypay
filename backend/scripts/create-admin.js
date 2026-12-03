require('dotenv').config({ path: require('node:path').resolve(__dirname, '../.env') });

const { validateRuntimeEnvironment } = require('../src/config/environment');
const { pool, transaction } = require('../src/config/db');
const UserModel = require('../src/models/User');
const { recordAuditEvent } = require('../src/models/AuditLog');
const { passwordPolicyError } = require('../src/utils/passwordPolicy');

const main = async () => {
  validateRuntimeEnvironment(process.env);
  if (!process.argv.includes('--confirm-bootstrap')) {
    throw new Error('Pass --confirm-bootstrap to create the first system administrator');
  }

  const email = (process.env.BOOTSTRAP_ADMIN_EMAIL || '').trim().toLowerCase();
  const fullName = (process.env.BOOTSTRAP_ADMIN_NAME || '').trim();
  const password = process.env.BOOTSTRAP_ADMIN_PASSWORD || '';
  const countyId = Number(process.env.BOOTSTRAP_COUNTY_ID);
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new Error('BOOTSTRAP_ADMIN_EMAIL is invalid');
  if (!fullName || fullName.length > 255) throw new Error('BOOTSTRAP_ADMIN_NAME is required');
  const passwordError = passwordPolicyError(password);
  if (passwordError) throw new Error(passwordError);
  if (!Number.isSafeInteger(countyId) || countyId < 1) throw new Error('BOOTSTRAP_COUNTY_ID must be a positive integer');

  const userId = await transaction(async (client) => {
    await client.query("SELECT pg_advisory_xact_lock(hashtext('countypay-bootstrap-admin'))");
    const admins = await client.query("SELECT COUNT(*) AS count FROM users WHERE role = 'admin'");
    if (Number(admins.rows[0].count) > 0) {
      throw new Error('A system administrator already exists; bootstrap is one-time only');
    }

    const county = await client.query('SELECT id FROM counties WHERE id = $1', [countyId]);
    if (county.rows.length === 0) throw new Error('BOOTSTRAP_COUNTY_ID does not exist');
    const existingUser = await client.query('SELECT id FROM users WHERE LOWER(email) = $1', [email]);
    if (existingUser.rows.length > 0) throw new Error('An account already exists for that email');

    const passwordHash = await UserModel.hashPassword(password);
    const created = await client.query(
      `INSERT INTO users (county_id, ward_id, email, password_hash, full_name,
                          phone_number, role, is_active, created_at, updated_at)
       VALUES ($1, NULL, $2, $3, $4, NULL, 'admin', true, NOW(), NOW())
       RETURNING id`,
      [countyId, email, passwordHash, fullName]
    );
    await recordAuditEvent({
      countyId,
      userId: created.rows[0].id,
      action: 'account.bootstrap_admin.created',
      entityType: 'user',
      entityId: created.rows[0].id,
      newValues: { role: 'admin', isActive: true },
    }, client);
    return created.rows[0].id;
  });
  process.stdout.write(`Created first system administrator (user ID ${userId}).\n`);
};

main()
  .catch((error) => {
    process.stderr.write(`Administrator bootstrap failed: ${error.message}\n`);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
