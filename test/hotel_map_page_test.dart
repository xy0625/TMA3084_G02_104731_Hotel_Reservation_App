import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/hotel_map_page.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('parses hotel coordinates and display fields', () {
    final hotel = HotelMapLocation.tryParse('hotel-1', {
      'name': 'StayNest',
      'location': 'Kuala Lumpur',
      'latitude': 3.139,
      'longitude': 101.6869,
    });

    expect(hotel, isNotNull);
    expect(hotel!.id, 'hotel-1');
    expect(hotel.name, 'StayNest');
    expect(hotel.location, 'Kuala Lumpur');
    expect(hotel.point.latitude, 3.139);
    expect(hotel.point.longitude, 101.6869);
  });

  test('accepts short coordinate field names', () {
    final hotel = HotelMapLocation.tryParse('hotel-2', {
      'lat': 1.4927,
      'lng': 103.7414,
    });

    expect(hotel, isNotNull);
    expect(hotel!.name, 'Hotel');
    expect(hotel.location, 'Unknown location');
  });

  test('rejects missing and out-of-range coordinates', () {
    expect(
      HotelMapLocation.tryParse('missing', {'name': 'No coordinates'}),
      isNull,
    );
    expect(
      HotelMapLocation.tryParse('invalid', {'latitude': 91, 'longitude': 101}),
      isNull,
    );
  });

  test('finds the nearest hotel to the requested location', () {
    final hotels = [
      HotelMapLocation.tryParse('far', {
        'name': 'Far Hotel',
        'latitude': 1.50,
        'longitude': 110.43,
      })!,
      HotelMapLocation.tryParse('near', {
        'name': 'Near Hotel',
        'latitude': 1.4682,
        'longitude': 110.4291,
      })!,
    ];

    final nearest = findNearestHotel(hotels, hotels.last.point);

    expect(nearest, isNotNull);
    expect(nearest!.hotel.id, 'near');
    expect(nearest.distanceMeters, 0);
  });

  test('returns no nearest hotel when there are no mapped hotels', () {
    expect(findNearestHotel([], const LatLng(1.46, 110.43)), isNull);
  });

  testWidgets('loads hotel markers and shows selected hotel details', (
    tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    await firestore.collection('hotels').doc('roxy').set({
      'name': 'Roxy Aiman Hotel',
      'location': 'Kota Samarahan',
      'latitude': 1.4681509,
      'longitude': 110.4290985,
    });

    await tester.pumpWidget(
      MaterialApp(home: HotelMapPage(firestore: firestore)),
    );
    await tester.pumpAndSettle();

    final marker = find.byTooltip('Roxy Aiman Hotel');
    expect(marker, findsOneWidget);
    await tester.tap(marker);
    await tester.pump();

    expect(find.text('Roxy Aiman Hotel'), findsOneWidget);
    expect(find.text('Kota Samarahan'), findsOneWidget);
  });
}
