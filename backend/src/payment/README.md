# M-Pesa Payment Integration

## Overview
This module handles M-Pesa Daraja API integration for STK Push payments and callback processing.

## Daraja API Flow

### 1. STK Push Initiation
```
Client → Backend → M-Pesa API
1. Officer initiates payment
2. Backend validates transaction
3. Backend calls M-Pesa STK Push API
4. M-Pesa sends push notification to customer's phone
5. Backend returns CheckoutRequestID to client
```

### 2. Customer Payment
```
Customer Phone:
1. Receives M-Pesa prompt
2. Enters PIN
3. Confirms payment
```

### 3. Callback Processing
```
M-Pesa → Backend Callback URL
1. M-Pesa sends payment result
2. Backend validates callback
3. Backend updates transaction status
4. Backend emits real-time event to county room
5. Backend stores receipt data
```

## API Endpoints

### POST /api/mpesa/stk-push
Initiate STK Push payment request.

**Request:**
```json
{
  "transaction_id": "uuid",
  "phone_number": "254712345678",
  "amount": 1000,
  "account_reference": "PARKING-001",
  "transaction_desc": "Parking Fee Payment"
}
```

**Response:**
```json
{
  "success": true,
  "message": "STK push sent successfully",
  "data": {
    "CheckoutRequestID": "ws_CO_123456789",
    "MerchantRequestID": "12345-67890-1",
    "ResponseCode": "0",
    "ResponseDescription": "Success. Request accepted for processing"
  }
}
```

### POST /api/mpesa/callback
M-Pesa callback endpoint (called by Safaricom).

**Request (from M-Pesa):**
```json
{
  "Body": {
    "stkCallback": {
      "MerchantRequestID": "12345-67890-1",
      "CheckoutRequestID": "ws_CO_123456789",
      "ResultCode": 0,
      "ResultDesc": "The service request is processed successfully.",
      "CallbackMetadata": {
        "Item": [
          {"Name": "Amount", "Value": 1000},
          {"Name": "MpesaReceiptNumber", "Value": "QGH12345XY"},
          {"Name": "TransactionDate", "Value": 20230615143022},
          {"Name": "PhoneNumber", "Value": 254712345678}
        ]
      }
    }
  }
}
```

### GET /api/mpesa/query/:checkoutRequestId
Query transaction status from M-Pesa.

**Response:**
```json
{
  "success": true,
  "data": {
    "ResultCode": "0",
    "ResultDesc": "The service request is processed successfully.",
    "ResponseCode": "0"
  }
}
```

## Environment Variables

Required in `.env`:
```env
# M-Pesa Daraja API Credentials
MPESA_CONSUMER_KEY=your_consumer_key
MPESA_CONSUMER_SECRET=your_consumer_secret
MPESA_PASSKEY=your_passkey
MPESA_SHORTCODE=174379
MPESA_ENVIRONMENT=sandbox # or production

# Callback URL
MPESA_CALLBACK_URL=https://yourdomain.com/api/mpesa/callback
```

## Result Codes

| Code | Description |
|------|-------------|
| 0 | Success |
| 1 | Insufficient Balance |
| 1032 | Request cancelled by user |
| 1037 | Timeout - user didn't enter PIN |
| 2001 | Invalid initiator information |

## Security Considerations

1. **Callback Validation**: Always validate M-Pesa callbacks using IP whitelist
2. **Idempotency**: Handle duplicate callbacks gracefully
3. **County Isolation**: Ensure transaction belongs to officer's county
4. **Timeout Handling**: Set transaction to 'failed' after 2 minutes if no callback
5. **Retry Logic**: Implement exponential backoff for API failures

## Testing

### Sandbox Test Credentials
- **Shortcode**: 174379
- **Passkey**: Provided by Safaricom
- **Test Phone**: 254708374149

### Test Scenarios
1. Successful payment
2. User cancellation
3. Insufficient balance
4. Timeout (no PIN entry)
5. Network failure

## Files

- `mpesa_service.js` - Core M-Pesa API integration
- `callback_handler.js` - Process M-Pesa callbacks
- `../controllers/mpesaController.js` - HTTP request handlers
- `../routes/mpesa.js` - Route definitions

## Integration with Transaction Flow

```javascript
// 1. Officer creates transaction (status: 'pending')
const transaction = await Transaction.create({...});

// 2. Initiate STK push
const stkResponse = await mpesaService.initiateSTKPush({
  transaction_id: transaction.id,
  phone_number: '254712345678',
  amount: transaction.amount
});

// 3. Store CheckoutRequestID
await transaction.update({
  mpesa_checkout_id: stkResponse.CheckoutRequestID
});

// 4. Wait for callback (async)
// Callback updates transaction status to 'completed' or 'failed'

// 5. Real-time notification sent to county room
io.to(`county_${transaction.county_id}`).emit('transaction_updated', {
  transaction_id: transaction.id,
  status: 'completed'
});
```

## Error Handling

```javascript
try {
  const result = await mpesaService.initiateSTKPush(data);
  // Handle success
} catch (error) {
  if (error.code === 'MPESA_TIMEOUT') {
    // Handle timeout
  } else if (error.code === 'MPESA_INVALID_PHONE') {
    // Handle invalid phone
  } else {
    // Handle generic error
  }
}
```

## Monitoring

Log all M-Pesa interactions:
- STK push requests
- Callback receipts
- Query status calls
- Errors and timeouts

Use structured logging for easy debugging:
```javascript
logger.info('M-Pesa STK Push initiated', {
  transaction_id,
  phone_number,
  amount,
  checkout_request_id
});