Clean Up App Payment + Pricing Patch

Connected files:
- lib/services/pricing_service.dart
- lib/services/payment_service.dart
- lib/schedule_page.dart
- lib/booking_detail_page.dart
- lib/services/booking_service.dart
- lib/earning_cleaner.dart

What is connected:
1. Schedule Booking page now shows:
   - automatic service price
   - extra rooms
   - extra bathrooms
   - Cash / GCash / Maya payment selection
   - platform fee
   - cleaner earnings

2. When customer confirms booking:
   - bookings/{bookingId} is created
   - payments/{bookingId} is created automatically
   - price, paymentMethod, paymentStatus, platformFee, cleanerEarnings are saved in Firestore

3. Booking details page now shows:
   - total price
   - payment method and payment status
   - cleaner earnings / platform fee

4. Cleaner earnings page now reads from payments collection:
   - paid earnings
   - pending earnings
   - payment history

5. When cleaner completes a Cash/pay-on-service booking:
   - paymentStatus becomes paid
   - paidAt timestamp is added

Firestore collections used:
- bookings
- payments
- notifications

Run after extracting:
flutter pub get
flutter clean
flutter run
