import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';

const _testHotels = [
  HotelOption(
    id: 'hotel_001',
    name: 'Grand Hotel',
    location: 'Kuala Lumpur',
    pricePerNight: 180,
  ),
];

Future<void> pumpForm(
  WidgetTester tester, {
  String? initialHotelId,
  Future<void> Function(Map<String, dynamic> reservation)? reservationWriter,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: BookingFormPage(
        initialHotelId: initialHotelId,
        hotels: _testHotels,
        currentUserId: () => 'test-user',
        reservationWriter: reservationWriter ?? (_) async {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('AC1: empty form shows an error for every required field', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.tap(find.text('Reserve'));
    await tester.pump();

    expect(find.text('Please enter your name'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);
    expect(find.text('Please select a hotel'), findsOneWidget);
    expect(find.text('Choose a check-in date'), findsOneWidget);
    expect(find.text('Please accept the hotel policy'), findsOneWidget);
  });

  testWidgets('a hotel selected from the Hotels tab is preselected', (
    tester,
  ) async {
    await pumpForm(tester, initialHotelId: 'hotel_001');

    expect(find.text('Grand Hotel · Kuala Lumpur'), findsOneWidget);
  });

  testWidgets('AC2: phone number with fewer than 10 digits is rejected', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.enterText(field('Phone number'), '12345');
    await tester.tap(find.text('Reserve'));
    await tester.pump();

    expect(find.text('Use 10 or 11 digits, numbers only'), findsOneWidget);
  });

  testWidgets('AC3: name shorter than 3 characters is rejected', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.enterText(field('Guest name'), 'Al');
    await tester.tap(find.text('Reserve'));
    await tester.pump();

    expect(find.text('Name must have at least 3 characters'), findsOneWidget);
  });

  testWidgets(
    'AC4: selected hotel is saved as a reservation before choosing a room',
    (tester) async {
      Map<String, dynamic>? savedReservation;
      await pumpForm(
        tester,
        reservationWriter: (reservation) async {
          savedReservation = reservation;
        },
      );

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Grand Hotel · Kuala Lumpur').last);
      await tester.pumpAndSettle();
      await tester.enterText(field('Guest name'), 'Ali Hassan');
      await tester.enterText(field('Phone number'), '0123456789');
      await tester.tap(find.text('Choose check-in date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.tap(find.text('Reserve'));
      await tester.pumpAndSettle();

      expect(find.text('Choose Your Room'), findsOneWidget);
      expect(savedReservation?['uid'], 'test-user');
      expect(savedReservation?['hotelId'], 'hotel_001');
      expect(savedReservation?['hotelName'], 'Grand Hotel');
    },
  );

  testWidgets('AC5: typing a valid name removes the name error', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.tap(find.text('Reserve'));
    await tester.pump();
    expect(find.text('Please enter your name'), findsOneWidget);

    await tester.enterText(field('Guest name'), 'Ali Hassan');
    await tester.pump();

    expect(find.text('Please enter your name'), findsNothing);
  });
}
