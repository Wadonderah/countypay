const logger = require('../config/logger');

/**
 * Send through the operator-configured email webhook. The endpoint accepts
 * { from, to, subject, text } and uses bearer authentication.
 */
const sendEmail = async ({ to, subject, text }) => {
  const endpoint = process.env.EMAIL_API_URL;
  const apiKey = process.env.EMAIL_API_KEY;
  const from = process.env.EMAIL_FROM;
  if (!endpoint || !apiKey || !from) {
    if (process.env.NODE_ENV === 'production') {
      throw new Error('Email delivery is not configured');
    }
    logger.info('Email delivery skipped because no development email provider is configured');
    return false;
  }

  const response = await fetch(endpoint, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ from, to, subject, text }),
    signal: AbortSignal.timeout(8000),
  });
  if (!response.ok) {
    logger.error('Email provider rejected a message', { status: response.status });
    throw new Error('Email provider request failed');
  }
  return true;
};

module.exports = { sendEmail };
