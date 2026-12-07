import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'room_list_page.dart';
import 'room_type.dart';
import 'validators.dart';

class HotelOption {
  const HotelOption({
    required this.id,
    required this.name,
    required this.location,
    required this.pricePerNight,
  });

  factory HotelOption.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final name = data['name'];
    final location = data['location'];
    final pricePerNight = data['pricePerNight'];
    if (name is! String || location is! String || pricePerNight is! num) {
      throw FormatException(
        'Hotel "${document.id}" must have name, location, and pricePerNight.',
      );
    }

    return HotelOption(
      id: document.id,
      name: name,
      location: location,
      pricePerNight: pricePerNight,
    );
  }

  final String id;
  final String name;
  final String location;
  final num pricePerNight;
}

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({
    super.key,
    this.initialHotelId,
    this.hotels,
    this.currentUserId,
    this.reservationWriter,
  });

  final String? initialHotelId;
  final List<HotelOption>? hotels;
  final String? Function()? currentUserId;
  final Future<void> Function(Map<String, dynamic> reservation)?
  reservationWriter;

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  late final Future<List<HotelOption>> _hotelsFuture;
  String? _selectedHotelId;
  DateTime? _checkIn;
  double _guests = 2;
  RoomPreference _room = RoomPreference.double;
  bool _breakfast = false;
  bool _accepted = false;
  String? _dateError;
  String? _policyError;

  @override
  void initState() {
    super.initState();
    _selectedHotelId = widget.initialHotelId;
    final hotels = widget.hotels;
    _hotelsFuture = hotels == null ? _loadHotels() : Future.value(hotels);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _checkIn = picked;
      _dateError = null;
    });
  }

  Future<List<HotelOption>> _loadHotels() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('hotels')
        .get();
    return snapshot.docs.map(HotelOption.fromDocument).toList();
  }

  Future<void> _submit(List<HotelOption> hotels) async {
    final formIsValid = _formKey.currentState!.validate();
    final dateError = validateCheckIn(_checkIn);
    final policyError = validateAgreement(_accepted);
    setState(() {
      _dateError = dateError;
      _policyError = policyError;
    });
    if (!formIsValid || dateError != null || policyError != null) return;

    HotelOption? selectedHotel;
    for (final hotel in hotels) {
      if (hotel.id == _selectedHotelId) {
        selectedHotel = hotel;
        break;
      }
    }
    if (selectedHotel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an available hotel')),
      );
      return;
    }

    final guest = _nameController.text.trim();
    final checkInText = MaterialLocalizations.of(context)
        .formatShortDate(_checkIn!);
    final userId = widget.currentUserId != null
        ? widget.currentUserId!()
        : FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to make a reservation')),
      );
      return;
    }

    final reservation = <String, dynamic>{
      'uid': userId,
      'hotelId': selectedHotel.id,
      'hotelName': selectedHotel.name,
      'hotelLocation': selectedHotel.location,
      'pricePerNight': selectedHotel.pricePerNight,
      'guestName': guest,
      'phone': _phoneController.text.trim(),
      'checkIn': Timestamp.fromDate(_checkIn!),
      'guests': _guests.round(),
      'roomPreference': _room.name,
      'breakfast': _breakfast,
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      final writer = widget.reservationWriter;
      if (writer != null) {
        await writer(reservation);
      } else {
        await FirebaseFirestore.instance
            .collection('reservations')
            .add(reservation);
      }
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Unable to save reservation')),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Reservation saved for $guest')));
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoomListPage(
          preferred: _room,
          guests: _guests.round(),
          checkIn: checkInText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = _checkIn;
    final dateError = _dateError;
    final policyError = _policyError;
    final errorStyle = TextStyle(
      color: Theme.of(context).colorScheme.error,
      fontSize: 12,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Book a Room')),
      body: FutureBuilder<List<HotelOption>>(
        future: _hotelsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Unable to load hotels: ${snapshot.error}'),
            );
          }

          final hotels = snapshot.data ?? const <HotelOption>[];
          if (hotels.isEmpty) {
            return const Center(
              child: Text('No hotels found in the hotels collection.'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _selectedHotelId,
                    decoration: const InputDecoration(
                      labelText: 'Hotel',
                      prefixIcon: Icon(Icons.hotel),
                      border: OutlineInputBorder(),
                    ),
                    items: hotels
                        .map(
                          (hotel) => DropdownMenuItem<String>(
                            value: hotel.id,
                            child: Text('${hotel.name} · ${hotel.location}'),
                          ),
                        )
                        .toList(),
                    validator: (value) =>
                        value == null ? 'Please select a hotel' : null,
                    onChanged: (value) =>
                        setState(() => _selectedHotelId = value),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    // Guest name
                    decoration: const InputDecoration(
                      labelText: 'Guest name',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                    ),
                    validator: validateName,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    // Phone number
                    decoration: const InputDecoration(
                      labelText: 'Phone number',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                    ),
                    validator: validatePhone,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      checkIn == null
                          ? 'Choose check-in date'
                          : MaterialLocalizations.of(context)
                                .formatShortDate(checkIn),
                    ),
                  ),
                  if (dateError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 12),
                      child: Text(dateError, style: errorStyle),
                    ),
                  const SizedBox(height: 16),
                  Text('Guests: ${_guests.round()}'),
                  Slider(
                    value: _guests,
                    min: 1,
                    max: 6,
                    divisions: 5,
                    label: _guests.round().toString(),
                    onChanged: (double value) =>
                        setState(() => _guests = value),
                  ),
                  SegmentedButton<RoomPreference>(
                    segments: const [
                      ButtonSegment(
                        value: RoomPreference.single,
                        label: Text('Single'),
                      ),
                      ButtonSegment(
                        value: RoomPreference.double,
                        label: Text('Double'),
                      ),
                      ButtonSegment(
                        value: RoomPreference.family,
                        label: Text('Family'),
                      ),
                    ],
                    selected: {_room},
                    onSelectionChanged: (Set<RoomPreference> next) =>
                        setState(() => _room = next.first),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      color: _breakfast
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SwitchListTile(
                      title: const Text('Include breakfast'),
                      value: _breakfast,
                      onChanged: (bool value) =>
                          setState(() => _breakfast = value),
                    ),
                  ),
                  CheckboxListTile(
                    title: const Text('I accept the hotel policy'),
                    value: _accepted,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (bool? value) {
                      setState(() {
                        _accepted = value ?? false;
                        _policyError = null;
                      });
                    },
                  ),
                  if (policyError != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(policyError, style: errorStyle),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _submit(hotels),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Reserve'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
