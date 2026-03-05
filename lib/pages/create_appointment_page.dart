import 'package:flutter/material.dart';
import '../services/appointment_service.dart';

const pinkFanta = Color(0xFFFF3D8D);

class CreateAppointmentPage extends StatefulWidget {
  const CreateAppointmentPage({super.key});

  @override
  State<CreateAppointmentPage> createState() => _CreateAppointmentPageState();
}

class _CreateAppointmentPageState extends State<CreateAppointmentPage> {
  final _formKey = GlobalKey<FormState>();
  final _keluhanController = TextEditingController();
  DateTime? _selectedDate;
  String? _selectedTime;
  bool _isSubmitting = false;
  bool _loadingSlots = false;
  bool _isHoliday = false;
  String? _holidayMessage;
  String? _error;

  // Fixed clinic hours: 16:00 - 20:00 (every 30 minutes)
  final List<String> _allSlots = [
    '16:00',
    '16:30',
    '17:00',
    '17:30',
    '18:00',
    '18:30',
    '19:00',
    '19:30',
    '20:00',
  ];

  List<String> _unavailableSlots = [];

  @override
  void dispose() {
    _keluhanController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedTime = null;
        _unavailableSlots = [];
        _loadingSlots = true;
      });
      await _loadUnavailableSlots(picked);
    }
  }

  Future<void> _loadUnavailableSlots(DateTime date) async {
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    try {
      final result = await AppointmentService.getAvailableSlots(dateStr);
      debugPrint('Slots API response: $result');

      final List<String> apiUnavailable =
          List<String>.from(result['unavailable'] ?? []);

      // Check if this date is a holiday
      final bool holiday = result['is_holiday'] == true;
      final String? holidayMsg = result['holiday_message'];

      // Also apply local past-time check (in case server time differs)
      final localPast = _getLocalPastSlots(date);

      setState(() {
        _isHoliday = holiday;
        _holidayMessage = holidayMsg;
        _unavailableSlots = {...apiUnavailable, ...localPast}.toList();
        _loadingSlots = false;
      });
    } catch (e) {
      debugPrint('getAvailableSlots ERROR: $e');
      // Fallback: apply local past-time check only
      setState(() {
        _isHoliday = false;
        _holidayMessage = null;
        _unavailableSlots = _getLocalPastSlots(date);
        _loadingSlots = false;
      });
    }
  }

  /// Returns slots that have already passed based on DEVICE local time
  List<String> _getLocalPastSlots(DateTime date) {
    final now = DateTime.now();
    if (date.year != now.year ||
        date.month != now.month ||
        date.day != now.day) return [];
    return _allSlots.where((slot) {
      final slotHour = int.parse(slot.split(':')[0]);
      final slotMin = int.parse(slot.split(':')[1]);
      final slotTime = DateTime(now.year, now.month, now.day, slotHour, slotMin);
      return now.isAfter(slotTime);
    }).toList();
  }

  bool _isSlotUnavailable(String slot) => _unavailableSlots.contains(slot);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tanggal terlebih dahulu')),
      );
      return;
    }
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih waktu terlebih dahulu')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final dateStr =
          '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';

      await AppointmentService.createAppointment({
        'tanggal_diminta': dateStr,
        'jam_diminta': _selectedTime,
        'keluhan': _keluhanController.text.trim(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Janji temu berhasil dibuat')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Janji Temu'),
        backgroundColor: pinkFanta,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                ),

              // Info banner
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: pinkFanta.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: pinkFanta.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: pinkFanta, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Klinik buka pukul 16:00 – 20:00. Pilih tanggal untuk melihat slot tersedia.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

              // Holiday warning banner
              if (_isHoliday && _holidayMessage != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade300, width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.event_busy, color: Colors.red.shade700, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '⚠️ Klinik Tidak Buka',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red.shade700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _holidayMessage!,
                              style: TextStyle(
                                color: Colors.red.shade900,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              // Date picker
              const Text(
                'Tanggal',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _selectDate,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: pinkFanta),
                      const SizedBox(width: 12),
                      Text(
                        _selectedDate != null
                            ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                            : 'Pilih tanggal',
                        style: TextStyle(
                          color: _selectedDate != null
                              ? Colors.black
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Time slots
              Row(
                children: [
                  const Text(
                    'Pilih Jam',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  if (_loadingSlots) ...[
                    const SizedBox(width: 10),
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: pinkFanta,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (_selectedDate == null)
                Text(
                  'Pilih tanggal dulu untuk melihat slot tersedia.',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allSlots.map((slot) {
                    final isSelected = _selectedTime == slot;
                    final isUnavailable = _isSlotUnavailable(slot);

                    return GestureDetector(
                      onTap: isUnavailable || _loadingSlots
                          ? null
                          : () => setState(() => _selectedTime = slot),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: isUnavailable
                              ? Colors.grey.shade100
                              : isSelected
                                  ? pinkFanta
                                  : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isUnavailable
                                ? Colors.grey.shade300
                                : isSelected
                                    ? pinkFanta
                                    : Colors.grey.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isUnavailable)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Icon(Icons.lock_outline,
                                    size: 13,
                                    color: Colors.grey.shade400),
                              ),
                            Text(
                              slot,
                              style: TextStyle(
                                color: isUnavailable
                                    ? Colors.grey.shade400
                                    : isSelected
                                        ? Colors.white
                                        : Colors.black87,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                decoration: isUnavailable
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 8),
              // Legend
              if (_selectedDate != null)
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('Tidak tersedia',
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey.shade500)),
                    const SizedBox(width: 12),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: pinkFanta,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('Dipilih',
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey.shade500)),
                  ],
                ),
              const SizedBox(height: 16),

              // Keluhan
              const Text(
                'Keluhan',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _keluhanController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Jelaskan keluhan Anda...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: pinkFanta),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Keluhan tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Submit
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pinkFanta,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Buat Janji',
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
