# TMS Driver

Android Flutter app for assigned trips, trip progress, vehicle checks, emergency help, signed POD, driver expense claims, offline trip documents, and active-trip location sharing. Uses NestJS backend at `D:\ankpal\tms\tms-backend`.

## Start

1. Start backend with its configured PostgreSQL database. Run backend `npm run migrate` before serving requests; it creates `trip_locations` and `driver_trip_events` where pending. For local development, `DB_SYNC=alter` can sync new tables.
2. For Demo Roadways, run `npm run demo:driver` in backend against existing demo database. This adds login for seeded Vikram Singh without resetting database. Sign in with `driver@demo.test` / `Demo@1234`. Debug builds show a **Use demo login** button. For other companies, create a driver user in TMS office UI with `User type = driver`, `Role = DRIVER`, and linked driver.
3. Start Android emulator, then in this folder run `flutter run`. Default API is `http://10.0.2.2:3001/api`.
4. On physical phone, run `flutter run --dart-define=API_BASE_URL=http://YOUR_COMPUTER_LAN_IP:3001/api`. Phone and backend must share network. For production, supply HTTPS URL.

Driver can view assigned trips, record pickup/delivery progress, submit vehicle checks with defect photo, send SOS with available GPS and call office, report issues, call trip contacts, submit receiver-signed POD per LR, submit Pending expense claims with receipt photos, and share latest location while trip is Dispatched. Fuel claims require receipt and pump/slip details. Office sees progress, SOS, checks and receipts in Trips > Driver Updates, can upload trip PDF/JPEG/PNG documents, and can reject claims with reason from Driver Advances & Expenses. Driver sees approval, rejection reason and trip settlement status. Fuel/petrol entered here is a **Pending reimbursement claim** in driver ledger, not automatic `fuel_entries` record. Do not enter same purchase again in fuel entries unless reconciling the claim.

POD photos save under backend `uploads/driver-pods`; receiver signatures under `uploads/driver-signatures`; issue and vehicle-check photos under `uploads/driver-issues`; receipts under `uploads/driver-expenses`; trip files under `uploads/trip-documents`. Persist and back up these folders on deployment. No cloud storage configured.

Offline POD, vehicle check, SOS, progress, issue and expense commands and their photos stay on device until sync; latest unsent location is saved. Failed submissions stay visible for retry. App syncs on reconnect and checks assignments every 15 seconds while open. Android background sync and assignment polling have a 15-minute minimum interval and depend on OS battery policy. Fully closed instant push requires a Firebase project and is not configured. First trip fetch establishes alert baseline; later assignments trigger local notifications if permission is granted. Uploaded trip files download into private app storage for offline viewing; Android needs a compatible file viewer for PDFs. Cached trips and files may be stale while offline. Sign-out deletes cached files.

Location sharing starts only when driver taps **Start sharing** on a dispatched trip. Same action opens Google Maps driving navigation from phone's current location to trip destination from database. Saved destination coordinates take priority; otherwise station name, city and address form Maps search. Android shows persistent notification while geolocator foreground service runs. Tap **Stop sharing** to end it. Background behavior and battery management need physical-device validation before rollout. Current server keeps latest coordinate, not full route history.

## Checks

Run `flutter analyze`, `flutter test`, and `flutter build apk --debug`. Backend: `npm run typecheck`, `npm run build`, targeted driver-app tests. Use disposable PostgreSQL database for migration/startup verification.
