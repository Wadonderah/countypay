const express = require('express');
const { authenticate } = require('../middleware/auth');
const { enforceCountyIsolation } = require('../middleware/countyIsolation');
const { getIntegrationStatus } = require('../controllers/mpesaStatusController');

const router = express.Router();

// This deployment exposes status only. The legacy STK/callback routes remain
// unmounted until their transaction lifecycle and Daraja configuration are
// fully implemented and reviewed.
router.get('/status', authenticate, enforceCountyIsolation, getIntegrationStatus);

module.exports = router;
