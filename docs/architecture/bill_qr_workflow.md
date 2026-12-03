# Bill QR intake and duplicate warning

Revenue officers can scan a CountyPay bill QR from the payment form. The app
accepts version 1 bill links in this format:

```text
countypay://bill?v=1&service=Parking%20fee&amountMinor=5000&account=ABC-123
```

`amountMinor` is the KES amount in cents (so `5000` is KSh 50.00). The service
must match a service available in the officer form. QR data is treated as
untrusted input: the app validates the structure, prefills the form, and asks
the officer to review it. It never starts or confirms a payment.

Before adding a payment to the current preview session, the screen warns when
the service, amount, payment method, and a known payer identity match a record
from the last ten minutes. The officer can review the activity list or continue
after checking. This is a local duplicate warning; it is not server-side
idempotency or reconciliation, and it does not persist between app sessions.

Mobile builds use the existing camera permission and QR scanner package. Web
builds can paste the bill link into the same dialog.
