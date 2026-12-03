const logger = require('../config/logger');
const mpesaService = require('./mpesa_service');
const Transaction = require('../models/Transaction');
const { getIO } = require('../config/socket');

/**
 * M-Pesa Callback Handler
 * Processes payment callbacks from M-Pesa Daraja API
 */
class CallbackHandler {
  /**
   * Process M-Pesa STK Push callback
   * @param {Object} callbackData - Callback data from M-Pesa
   * @returns {Object} Processing result
   */
  async processSTKCallback(callbackData) {
    try {
      // Validate callback structure
      if (!mpesaService.validateCallback(callbackData)) {
        logger.error('Invalid M-Pesa callback structure', { callbackData });
        return {
          success: false,
          message: 'Invalid callback data'
        };
      }

      const callback = callbackData.Body.stkCallback;
      const checkoutRequestId = callback.CheckoutRequestID;
      const merchantRequestId = callback.MerchantRequestID;
      const resultCode = callback.ResultCode;
      const resultDesc = callback.ResultDesc;

      logger.info('Processing M-Pesa callback', {
        CheckoutRequestID: checkoutRequestId,
        MerchantRequestID: merchantRequestId,
        ResultCode: resultCode
      });

      // Find transaction by CheckoutRequestID
      const transaction = await Transaction.findByCheckoutRequestId(checkoutRequestId);

      if (!transaction) {
        logger.warn('Transaction not found for callback', {
          CheckoutRequestID: checkoutRequestId
        });
        
        // Still return success to M-Pesa to avoid retries
        return {
          success: true,
          message: 'Transaction not found'
        };
      }

      // Check if already processed (idempotency)
      if (transaction.status === 'completed' || transaction.status === 'failed') {
        logger.info('Callback already processed', {
          transaction_id: transaction.id,
          status: transaction.status
        });
        
        return {
          success: true,
          message: 'Already processed'
        };
      }

      // Parse result code
      const { status, message } = mpesaService.parseResultCode(resultCode);

      // Extract payment details from metadata (if successful)
      let paymentDetails = {};
      if (resultCode === 0 && callback.CallbackMetadata) {
        paymentDetails = mpesaService.extractCallbackMetadata(
          callback.CallbackMetadata.Item
        );
      }

      // Update transaction
      const updateData = {
        status,
        mpesa_result_code: resultCode,
        mpesa_result_desc: resultDesc,
        payment_status_message: message,
        updated_at: new Date()
      };

      // Add payment details if successful
      if (resultCode === 0) {
        updateData.mpesa_receipt_number = paymentDetails.mpesa_receipt;
        updateData.payment_phone = paymentDetails.phone_number;
        updateData.completed_at = new Date();
      }

      // Update transaction in database
      await Transaction.update(transaction.id, updateData);

      logger.info('Transaction updated from callback', {
        transaction_id: transaction.id,
        status,
        mpesa_receipt: paymentDetails.mpesa_receipt
      });

      // Emit real-time event to county room
      await this.emitTransactionUpdate(transaction.county_id, {
        transaction_id: transaction.id,
        status,
        mpesa_receipt: paymentDetails.mpesa_receipt,
        amount: transaction.amount,
        service_name: transaction.service_name,
        officer_name: transaction.officer_name,
        timestamp: new Date()
      });

      // If successful, generate receipt
      if (resultCode === 0) {
        // Queue receipt generation (async)
        this.queueReceiptGeneration(transaction.id).catch(err => {
          logger.error('Receipt generation failed', {
            transaction_id: transaction.id,
            error: err.message
          });
        });
      }

      return {
        success: true,
        message: 'Callback processed successfully',
        transaction_id: transaction.id,
        status
      };
    } catch (error) {
      logger.error('Callback processing failed', {
        error: error.message,
        stack: error.stack,
        callbackData
      });

      // Return success to M-Pesa to avoid retries
      // Log error for manual investigation
      return {
        success: true,
        message: 'Error logged for investigation'
      };
    }
  }

  /**
   * Emit real-time transaction update to county room
   * @param {number} countyId - County ID
   * @param {Object} data - Transaction update data
   */
  async emitTransactionUpdate(countyId, data) {
    try {
      const io = getIO();
      if (io) {
        const roomName = `county_${countyId}`;
        io.to(roomName).emit('transaction_updated', data);
        
        logger.info('Real-time event emitted', {
          room: roomName,
          event: 'transaction_updated',
          transaction_id: data.transaction_id
        });
      }
    } catch (error) {
      logger.error('Failed to emit real-time event', {
        error: error.message,
        countyId,
        data
      });
    }
  }

  /**
   * Queue receipt generation (async)
   * @param {string} transactionId - Transaction ID
   */
  async queueReceiptGeneration(transactionId) {
    try {
      // Import here to avoid circular dependency
      const { generateReceipt } = require('../utils/generateReceipt');
      
      // Generate receipt asynchronously
      setTimeout(async () => {
        try {
          await generateReceipt(transactionId);
          logger.info('Receipt generated', { transaction_id: transactionId });
        } catch (err) {
          logger.error('Receipt generation error', {
            transaction_id: transactionId,
            error: err.message
          });
        }
      }, 1000); // 1 second delay
    } catch (error) {
      logger.error('Failed to queue receipt generation', {
        transaction_id: transactionId,
        error: error.message
      });
    }
  }

  /**
   * Handle timeout for pending transactions
   * Called by a scheduled job to mark transactions as failed after timeout
   * @param {number} timeoutMinutes - Timeout in minutes (default: 2)
   */
  async handleTimeouts(timeoutMinutes = 2) {
    try {
      const cutoffTime = new Date(Date.now() - timeoutMinutes * 60 * 1000);
      
      // Find pending transactions older than cutoff
      const timedOutTransactions = await Transaction.findPendingOlderThan(cutoffTime);

      logger.info('Processing transaction timeouts', {
        count: timedOutTransactions.length,
        cutoff: cutoffTime
      });

      for (const transaction of timedOutTransactions) {
        // Query M-Pesa for status
        try {
          if (transaction.mpesa_checkout_request_id) {
            const status = await mpesaService.queryTransactionStatus(
              transaction.mpesa_checkout_request_id
            );

            // Update based on query result
            const { status: txStatus, message } = mpesaService.parseResultCode(
              status.ResultCode
            );

            await Transaction.update(transaction.id, {
              status: txStatus,
              mpesa_result_code: status.ResultCode,
              mpesa_result_desc: status.ResultDesc,
              payment_status_message: message,
              updated_at: new Date()
            });

            logger.info('Timeout transaction updated from query', {
              transaction_id: transaction.id,
              status: txStatus
            });
          } else {
            // No checkout ID, mark as failed
            await Transaction.update(transaction.id, {
              status: 'failed',
              payment_status_message: 'Payment timeout - no response from M-Pesa',
              updated_at: new Date()
            });

            logger.info('Timeout transaction marked as failed', {
              transaction_id: transaction.id
            });
          }

          // Emit real-time update
          await this.emitTransactionUpdate(transaction.county_id, {
            transaction_id: transaction.id,
            status: 'timeout',
            timestamp: new Date()
          });
        } catch (error) {
          logger.error('Failed to process timeout transaction', {
            transaction_id: transaction.id,
            error: error.message
          });
        }
      }

      return {
        success: true,
        processed: timedOutTransactions.length
      };
    } catch (error) {
      logger.error('Timeout handling failed', {
        error: error.message,
        stack: error.stack
      });

      throw error;
    }
  }

  /**
   * Validate callback IP address (security)
   * M-Pesa callbacks come from specific IP ranges
   * @param {string} ipAddress - Request IP address
   * @returns {boolean} True if valid
   */
  validateCallbackIP(ipAddress) {
    // M-Pesa callback IP ranges (update based on Safaricom documentation)
    const allowedIPs = [
      '196.201.214.200',
      '196.201.214.206',
      '196.201.213.114',
      '196.201.214.207',
      '196.201.214.208',
      '196.201.213.44',
      '196.201.212.127',
      '196.201.212.138',
      '196.201.212.129',
      '196.201.212.136',
      '196.201.212.74'
    ];

    // In development, allow localhost
    if (process.env.NODE_ENV === 'development') {
      if (ipAddress === '127.0.0.1' || ipAddress === '::1' || ipAddress === 'localhost') {
        return true;
      }
    }

    return allowedIPs.includes(ipAddress);
  }

  /**
   * Log callback for audit trail
   * @param {Object} callbackData - Callback data
   * @param {string} ipAddress - Request IP
   */
  async logCallback(callbackData, ipAddress) {
    try {
      logger.info('M-Pesa callback received', {
        ip: ipAddress,
        timestamp: new Date(),
        callback: callbackData
      });

      // Optionally store in database for audit
      // await CallbackLog.create({ ... });
    } catch (error) {
      logger.error('Failed to log callback', {
        error: error.message
      });
    }
  }
}

// Export singleton instance
module.exports = new CallbackHandler();

// Made with Bob
