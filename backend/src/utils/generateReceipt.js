const PDFDocument = require('pdfkit');
const fs = require('fs');
const path = require('path');
const Transaction = require('../models/Transaction');
const County = require('../models/County');
const logger = require('../config/logger');

/**
 * Generate PDF Receipt for Transaction
 * Creates a professional receipt with county branding
 */

/**
 * Generate receipt for a transaction
 * @param {string} transactionId - Transaction ID
 * @returns {Promise<string>} Path to generated PDF
 */
async function generateReceipt(transactionId) {
  try {
    // Fetch transaction with related data
    const transaction = await Transaction.findByIdWithDetails(transactionId);

    if (!transaction) {
      throw new Error('Transaction not found');
    }

    // Fetch county information
    const county = await County.findById(transaction.county_id);

    if (!county) {
      throw new Error('County not found');
    }

    // Create receipts directory if it doesn't exist
    const receiptsDir = path.join(__dirname, '../../receipts');
    if (!fs.existsSync(receiptsDir)) {
      fs.mkdirSync(receiptsDir, { recursive: true });
    }

    // Generate filename
    const filename = `receipt_${transaction.transaction_ref}_${Date.now()}.pdf`;
    const filepath = path.join(receiptsDir, filename);

    // Create PDF document
    const doc = new PDFDocument({
      size: 'A4',
      margins: { top: 50, bottom: 50, left: 50, right: 50 }
    });

    // Pipe to file
    const stream = fs.createWriteStream(filepath);
    doc.pipe(stream);

    // Add content to PDF
    addHeader(doc, county);
    addTransactionDetails(doc, transaction);
    addPaymentInfo(doc, transaction);
    addFooter(doc, transaction);

    // Finalize PDF
    doc.end();

    // Wait for file to be written
    await new Promise((resolve, reject) => {
      stream.on('finish', resolve);
      stream.on('error', reject);
    });

    logger.info('Receipt generated', {
      transaction_id: transactionId,
      filepath
    });

    return filepath;
  } catch (error) {
    logger.error('Receipt generation failed', {
      error: error.message,
      transaction_id: transactionId
    });
    throw error;
  }
}

/**
 * Add header section to PDF
 * @param {PDFDocument} doc - PDF document
 * @param {Object} county - County data
 */
function addHeader(doc, county) {
  // County name
  doc.fontSize(24)
     .font('Helvetica-Bold')
     .text(county.name.toUpperCase(), { align: 'center' });

  doc.fontSize(12)
     .font('Helvetica')
     .text('County Government', { align: 'center' })
     .moveDown(0.5);

  // Receipt title
  doc.fontSize(18)
     .font('Helvetica-Bold')
     .text('OFFICIAL RECEIPT', { align: 'center' })
     .moveDown(1);

  // Horizontal line
  doc.moveTo(50, doc.y)
     .lineTo(545, doc.y)
     .stroke()
     .moveDown(1);
}

/**
 * Add transaction details section
 * @param {PDFDocument} doc - PDF document
 * @param {Object} transaction - Transaction data
 */
function addTransactionDetails(doc, transaction) {
  const startY = doc.y;
  const leftColumn = 50;
  const rightColumn = 300;

  // Left column
  doc.fontSize(10)
     .font('Helvetica-Bold')
     .text('Receipt No:', leftColumn, startY);
  
  doc.font('Helvetica')
     .text(transaction.transaction_ref, leftColumn, startY + 15);

  doc.font('Helvetica-Bold')
     .text('Date:', leftColumn, startY + 40);
  
  doc.font('Helvetica')
     .text(formatDate(transaction.created_at), leftColumn, startY + 55);

  doc.font('Helvetica-Bold')
     .text('Ward:', leftColumn, startY + 80);
  
  doc.font('Helvetica')
     .text(transaction.ward_name, leftColumn, startY + 95);

  // Right column
  doc.font('Helvetica-Bold')
     .text('Officer:', rightColumn, startY);
  
  doc.font('Helvetica')
     .text(transaction.officer_name, rightColumn, startY + 15);

  doc.font('Helvetica-Bold')
     .text('Time:', rightColumn, startY + 40);
  
  doc.font('Helvetica')
     .text(formatTime(transaction.created_at), rightColumn, startY + 55);

  if (transaction.payer_name) {
    doc.font('Helvetica-Bold')
       .text('Paid By:', rightColumn, startY + 80);
    
    doc.font('Helvetica')
       .text(transaction.payer_name, rightColumn, startY + 95);
  }

  doc.moveDown(8);

  // Horizontal line
  doc.moveTo(50, doc.y)
     .lineTo(545, doc.y)
     .stroke()
     .moveDown(1);
}

/**
 * Add payment information section
 * @param {PDFDocument} doc - PDF document
 * @param {Object} transaction - Transaction data
 */
function addPaymentInfo(doc, transaction) {
  // Service description
  doc.fontSize(12)
     .font('Helvetica-Bold')
     .text('Service:', 50);

  doc.fontSize(11)
     .font('Helvetica')
     .text(transaction.service_name, 50)
     .moveDown(1);

  // Payment method
  doc.fontSize(10)
     .font('Helvetica-Bold')
     .text('Payment Method:', 50);

  doc.font('Helvetica')
     .text(formatPaymentMethod(transaction.payment_method), 50);

  // M-Pesa receipt (if applicable)
  if (transaction.mpesa_receipt_number) {
    doc.font('Helvetica-Bold')
       .text('M-Pesa Receipt:', 50);
    
    doc.font('Helvetica')
       .text(transaction.mpesa_receipt_number, 50);
  }

  doc.moveDown(1);

  // Amount box
  const boxY = doc.y;
  doc.rect(50, boxY, 495, 60)
     .stroke();

  doc.fontSize(12)
     .font('Helvetica-Bold')
     .text('AMOUNT PAID', 60, boxY + 10);

  doc.fontSize(24)
     .font('Helvetica-Bold')
     .text(`KES ${formatAmount(transaction.amount)}`, 60, boxY + 28);

  doc.moveDown(5);

  // Amount in words
  doc.fontSize(10)
     .font('Helvetica-Oblique')
     .text(`(${numberToWords(transaction.amount)} Shillings Only)`, 50, doc.y, {
       align: 'center'
     })
     .moveDown(2);

  // Horizontal line
  doc.moveTo(50, doc.y)
     .lineTo(545, doc.y)
     .stroke()
     .moveDown(1);
}

/**
 * Add footer section
 * @param {PDFDocument} doc - PDF document
 * @param {Object} transaction - Transaction data
 */
function addFooter(doc, transaction) {
  // Notes (if any)
  if (transaction.notes) {
    doc.fontSize(9)
       .font('Helvetica-Bold')
       .text('Notes:', 50);
    
    doc.font('Helvetica')
       .text(transaction.notes, 50, doc.y, {
         width: 495,
         align: 'left'
       })
       .moveDown(1);
  }

  // Status
  doc.fontSize(10)
     .font('Helvetica-Bold')
     .text('Status:', 50);
  
  doc.font('Helvetica')
     .fillColor(transaction.status === 'completed' ? 'green' : 'orange')
     .text(transaction.status.toUpperCase(), 50)
     .fillColor('black')
     .moveDown(2);

  // Footer text
  const footerY = 750;
  
  doc.fontSize(8)
     .font('Helvetica-Oblique')
     .text('This is an official receipt generated electronically.', 50, footerY, {
       align: 'center',
       width: 495
     });

  doc.text('For inquiries, contact your county revenue office.', 50, footerY + 12, {
    align: 'center',
    width: 495
  });

  // Barcode or QR code placeholder (optional)
  doc.fontSize(7)
     .text(`Ref: ${transaction.transaction_ref}`, 50, footerY + 30, {
       align: 'center',
       width: 495
     });
}

/**
 * Format date to readable string
 * @param {Date} date - Date object
 * @returns {string} Formatted date
 */
function formatDate(date) {
  const d = new Date(date);
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return `${d.getDate()} ${months[d.getMonth()]} ${d.getFullYear()}`;
}

/**
 * Format time to readable string
 * @param {Date} date - Date object
 * @returns {string} Formatted time
 */
function formatTime(date) {
  const d = new Date(date);
  const hours = String(d.getHours()).padStart(2, '0');
  const minutes = String(d.getMinutes()).padStart(2, '0');
  return `${hours}:${minutes}`;
}

/**
 * Format payment method
 * @param {string} method - Payment method
 * @returns {string} Formatted method
 */
function formatPaymentMethod(method) {
  const methods = {
    'cash': 'Cash',
    'mpesa': 'M-Pesa',
    'card': 'Card',
    'bank_transfer': 'Bank Transfer'
  };
  return methods[method] || method;
}

/**
 * Format amount with commas
 * @param {number} amount - Amount
 * @returns {string} Formatted amount
 */
function formatAmount(amount) {
  return amount.toFixed(2).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}

/**
 * Convert number to words (simplified)
 * @param {number} num - Number to convert
 * @returns {string} Number in words
 */
function numberToWords(num) {
  const ones = ['', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'];
  const tens = ['', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'];
  const teens = ['Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen'];

  if (num === 0) return 'Zero';

  const amount = Math.floor(num);
  
  if (amount < 10) return ones[amount];
  if (amount < 20) return teens[amount - 10];
  if (amount < 100) {
    return tens[Math.floor(amount / 10)] + (amount % 10 ? ' ' + ones[amount % 10] : '');
  }
  if (amount < 1000) {
    return ones[Math.floor(amount / 100)] + ' Hundred' + (amount % 100 ? ' and ' + numberToWords(amount % 100) : '');
  }
  if (amount < 1000000) {
    return numberToWords(Math.floor(amount / 1000)) + ' Thousand' + (amount % 1000 ? ' ' + numberToWords(amount % 1000) : '');
  }

  return 'Amount Too Large';
}

/**
 * Generate receipt and return as buffer (for email/download)
 * @param {string} transactionId - Transaction ID
 * @returns {Promise<Buffer>} PDF buffer
 */
async function generateReceiptBuffer(transactionId) {
  try {
    const transaction = await Transaction.findByIdWithDetails(transactionId);
    const county = await County.findById(transaction.county_id);

    const doc = new PDFDocument({
      size: 'A4',
      margins: { top: 50, bottom: 50, left: 50, right: 50 }
    });

    // Collect PDF data in buffer
    const buffers = [];
    doc.on('data', buffers.push.bind(buffers));

    // Add content
    addHeader(doc, county);
    addTransactionDetails(doc, transaction);
    addPaymentInfo(doc, transaction);
    addFooter(doc, transaction);

    doc.end();

    // Wait for PDF generation to complete
    await new Promise((resolve, reject) => {
      doc.on('end', resolve);
      doc.on('error', reject);
    });

    return Buffer.concat(buffers);
  } catch (error) {
    logger.error('Receipt buffer generation failed', {
      error: error.message,
      transaction_id: transactionId
    });
    throw error;
  }
}

module.exports = {
  generateReceipt,
  generateReceiptBuffer
};

// Made with Bob
