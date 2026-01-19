import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lc_corp_assign/features/medicine/presentation/providers/medicine_provider.dart';
import 'package:lc_corp_assign/core/utils.dart';
import 'dart:math';

import '../../domain/entities/medicine.dart'; // Implied path for showToast

class AddMedicineScreen extends ConsumerStatefulWidget {
  final Medicine? medicine;
  const AddMedicineScreen({super.key, this.medicine});

  @override
  ConsumerState<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends ConsumerState<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;

  // List of schedules: { 'dose': Controller, 'time': DateTime }
  final List<Map<String, dynamic>> _schedules = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.medicine?.name ?? '');

    if (widget.medicine != null && widget.medicine!.schedules.isNotEmpty) {
      for (var schedule in widget.medicine!.schedules) {
        _schedules.add({
          'dose': TextEditingController(text: schedule.dose),
          'time': schedule.time,
          'notificationId': schedule.notificationId, // Keep ID for edits
        });
      }
    } else {
      // Default one empty schedule
      _addSchedule();
    }
  }

  void _addSchedule() {
    setState(() {
      _schedules.add({
        'dose': TextEditingController(),
        'time': null, // DateTime?
      });
    });
  }

  void _removeSchedule(int index) {
    if (_schedules.length > 1) {
      setState(() {
        (_schedules[index]['dose'] as TextEditingController).dispose();
        _schedules.removeAt(index);
      });
    } else {
      showToast("At least one schedule is required", isError: true);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (var s in _schedules) {
      (s['dose'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(int index) async {
    final currentVal = _schedules[index]['time'] as DateTime?;
    final initialTime = currentVal != null
        ? TimeOfDay.fromDateTime(currentVal)
        : TimeOfDay.now();

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      final now = DateTime.now();
      setState(() {
        _schedules[index]['time'] = DateTime(
          now.year,
          now.month,
          now.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  void _saveMedicine() {
    if (_formKey.currentState!.validate()) {
      // Validate times
      for (int i = 0; i < _schedules.length; i++) {
        if (_schedules[i]['time'] == null) {
          showToast(
            "Please select a time for schedule ${i + 1}",
            isError: true,
          );
          return;
        }
      }

      final schedulesData = _schedules.map((s) {
        return {
          'dose': (s['dose'] as TextEditingController).text,
          'time': s['time'] as DateTime,
          'notificationId': s['notificationId'], // might be null for new ones
        };
      }).toList();

      if (widget.medicine != null) {
        // Edit mode
        // We need to construct the schedules with correct IDs.
        // For existing ones, keep ID. For new ones, let provider/repo handle (or generate here).
        // The controller 'editMedicine' expects a complete object.
        // But we can't easily generate IDs here without UUID/Random import repeated.
        // Actually, let's reuse the logic: if we have ID, keep it. If not, generate.

        final List<DoseSchedule> newSchedules = schedulesData.map((data) {
          return DoseSchedule(
            time: data['time'] as DateTime,
            dose: data['dose'] as String,
            notificationId: data['notificationId'] ?? Random().nextInt(100000),
          );
        }).toList();

        final updatedMedicine = Medicine(
          id: widget.medicine!.id,
          name: _nameController.text,
          schedules: newSchedules,
        );

        ref
            .read(medicineControllerProvider.notifier)
            .editMedicine(updatedMedicine)
            .then((_) {
              if (mounted) {
                context.pop();
                context.pop();
                showToast("Medicine updated successfully");
              }
            })
            .catchError((e) {
              showToast("Failed to update medicine: $e", isError: true);
            });
      } else {
        // Add mode
        // pass raw maps to provider which handles ID generation
        ref
            .read(medicineControllerProvider.notifier)
            .addMedicine(
              name: _nameController.text,
              schedulesData: schedulesData,
            )
            .then((_) {
              if (mounted) {
                context.pop();
                showToast("Medicine added successfully");
              }
            })
            .catchError((e) {
              showToast("Failed to add medicine: $e", isError: true);
            });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.medicine != null ? 'Edit Medicine' : 'Add Medicine'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Medicine Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Please enter a name'
                    : null,
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.separated(
                  itemCount: _schedules.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final schedule = _schedules[index];
                    final time = schedule['time'] as DateTime?;
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Schedule ${index + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (_schedules.length > 1)
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _removeSchedule(index),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller:
                                schedule['dose'] as TextEditingController,
                            decoration: const InputDecoration(
                              labelText: 'Dose (e.g., 1 tablet)',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) => value == null || value.isEmpty
                                ? 'Please enter a dose'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  time != null
                                      ? 'Time: ${DateFormat('hh:mm a').format(time)}'
                                      : 'No time selected',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _pickTime(index),
                                icon: const Icon(Icons.access_time),
                                label: const Text('Pick Time'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _addSchedule,
                icon: const Icon(Icons.add),
                label: const Text('Add Another Schedule'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveMedicine,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    widget.medicine != null
                        ? 'Update Medicine'
                        : 'Save Medicine',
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
