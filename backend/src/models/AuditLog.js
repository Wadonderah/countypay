const { query } = require('../config/db');
const logger = require('../config/logger');

const recordAuditEvent = async (event, client = null) => {
  const runner = client || { query };
  try {
    await runner.query(
      `INSERT INTO audit_logs (
         county_id, user_id, action, entity_type, entity_id,
         old_values, new_values, ip_address, user_agent
       ) VALUES ($1, $2, $3, $4, $5, $6::jsonb, $7::jsonb, $8, $9)`,
      [
        event.countyId,
        event.userId ?? null,
        event.action,
        event.entityType,
        event.entityId ?? null,
        event.oldValues == null ? null : JSON.stringify(event.oldValues),
        event.newValues == null ? null : JSON.stringify(event.newValues),
        event.ipAddress ? String(event.ipAddress).slice(0, 45) : null,
        event.userAgent ? String(event.userAgent).slice(0, 512) : null,
      ]
    );
  } catch (error) {
    logger.error('Audit event write failed', { code: error.code, action: event.action });
    throw error;
  }
};

const auditContext = (req, extra = {}) => ({
  countyId: req.countyId ?? req.user?.countyId ?? null,
  userId: req.user?.userId ?? null,
  ipAddress: req.ip,
  userAgent: req.get?.('user-agent') || null,
  ...extra,
});

module.exports = { recordAuditEvent, auditContext };
