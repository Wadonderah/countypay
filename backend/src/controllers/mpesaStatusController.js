/** Read-only M-Pesa availability endpoint. Payment initiation stays disabled. */
exports.getIntegrationStatus = (req, res) => {
  res.json({
    success: true,
    data: {
      enabled: false,
      mode: 'disabled',
      message: 'M-Pesa payments are not configured for this environment.',
    },
  });
};
