import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/appointment/appointment_cubit.dart';
import 'package:autitrustapp/appointment/appointment_repository.dart';
import 'package:autitrustapp/appointment/appointment_state.dart';

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({super.key});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  final AppointmentRepository _repo = AppointmentRepository();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _didRunExpiryCleanup = false;

  final List<TimeOfDay> _slots = const [
    TimeOfDay(hour: 9, minute: 0),
    TimeOfDay(hour: 9, minute: 30),
    TimeOfDay(hour: 10, minute: 0),
    TimeOfDay(hour: 10, minute: 30),
    TimeOfDay(hour: 11, minute: 0),
    TimeOfDay(hour: 11, minute: 30),
    TimeOfDay(hour: 12, minute: 0),
    TimeOfDay(hour: 12, minute: 30),
    TimeOfDay(hour: 13, minute: 0),
    TimeOfDay(hour: 13, minute: 30),
    TimeOfDay(hour: 14, minute: 0),
    TimeOfDay(hour: 14, minute: 30),
    TimeOfDay(hour: 15, minute: 0),
    TimeOfDay(hour: 15, minute: 30),
    TimeOfDay(hour: 16, minute: 0),
    TimeOfDay(hour: 16, minute: 30),
  ];

  void _runExpiryCleanupOnce(String doctorId) {
    if (_didRunExpiryCleanup) return;
    if (doctorId.trim().isEmpty) return;

    _didRunExpiryCleanup = true;

    Future.microtask(() async {
      try {
        await _repo.cleanupExpiredAppointmentsForDoctor(doctorId);
      } catch (e) {
        debugPrint("Expiry cleanup failed: $e");
      }
    });
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/parent-shell');
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) => Theme(
        data: theme.copyWith(
          dialogBackgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          colorScheme: isDark
              ? const ColorScheme.dark(
            primary: AppColors.medicalTeal,
            onPrimary: Colors.white,
            surface: AppColors.darkSurface,
            onSurface: Colors.white,
          )
              : const ColorScheme.light(
            primary: AppColors.medicalTeal,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppColors.navyPrimary,
          ),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color:
                isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
                width: 1.2,
              ),
            ),
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedTime = null;
      });
    }
  }

  String _timeKey(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return "$hh:$mm";
  }

  String _timestampToLocalTimeKey(Timestamp timestamp) {
    final date = timestamp.toDate().toLocal();
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return "$hh:$mm";
  }

  bool _isPastSlot(TimeOfDay slot) {
    if (_selectedDate == null) return false;

    final now = DateTime.now();

    final slotDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      slot.hour,
      slot.minute,
    );

    return slotDateTime.isBefore(now);
  }

  DateTime _selectedStartDateTime() {
    return DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
  }

  Map<String, String> _readExtra(BuildContext context) {
    final extra = GoRouterState.of(context).extra;

    if (extra is Map<String, String>) {
      return extra;
    }

    if (extra is Map) {
      return extra.map(
            (key, value) => MapEntry(
          key.toString(),
          value?.toString() ?? "",
        ),
      );
    }

    return {};
  }

  String _slotStartLabel(TimeOfDay start) {
    final startDate = DateTime(2026, 1, 1, start.hour, start.minute);
    return DateFormat('h:mm a').format(startDate);
  }

  String _slotRangeLabel(TimeOfDay start) {
    final startDate = DateTime(2026, 1, 1, start.hour, start.minute);
    final endDate = startDate.add(const Duration(minutes: 30));

    final startText = DateFormat('h:mm a').format(startDate);
    final endText = DateFormat('h:mm a').format(endDate);

    return "$startText - $endText";
  }

  void _openChat({
    required String chatRoomId,
    required String doctorId,
    required String doctorName,
  }) {
    if (chatRoomId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Chat room is not ready yet."),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
      return;
    }

    context.push(
      '/chat',
      extra: {
        'roomId': chatRoomId,
        'chatRoomId': chatRoomId,
        'doctorId': doctorId,
        'doctorName': doctorName,
      },
    );
  }

  Widget _buildAppointmentStatusCard({
    required String doctorId,
    required String doctorName,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    if (doctorId.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _repo.parentDoctorChatRoom(
        doctorId: doctorId,
      ),
      builder: (context, chatSnapshot) {
        final chatExists = chatSnapshot.hasData && chatSnapshot.data!.exists;

        if (chatExists) {
          final chatRoomId = _repo.parentDoctorChatRoomId(
            doctorId: doctorId,
          );

          return _ConfirmedSwipeChatCard(
            isDark: isDark,
            doctorName: doctorName,
            onOpenChat: () {
              _openChat(
                chatRoomId: chatRoomId,
                doctorId: doctorId,
                doctorName: doctorName,
              );
            },
          );
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _repo.latestParentAppointmentForDoctor(
            doctorId: doctorId,
          ),
          builder: (context, appointmentSnapshot) {
            if (!appointmentSnapshot.hasData ||
                appointmentSnapshot.data!.docs.isEmpty) {
              return const SizedBox.shrink();
            }

            final doc = appointmentSnapshot.data!.docs.first;
            final data = doc.data();

            final status = (data["status"] ?? "").toString();

            if (status == "pending") {
              return _SimpleStatusCard(
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
                icon: Icons.hourglass_top_rounded,
                iconColor: Colors.orange,
                title: "Waiting for Doctor Confirmation",
                subtitle:
                "Your request has been sent. Chat will unlock after doctor confirms the appointment.",
              );
            }

            if (status == "declined") {
              return _SimpleStatusCard(
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
                icon: Icons.cancel_rounded,
                iconColor: Colors.redAccent,
                title: "Appointment Declined",
                subtitle:
                "Doctor declined this appointment. Please select another slot.",
              );
            }

            if (status == "expired") {
              return _SimpleStatusCard(
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
                icon: Icons.history_rounded,
                iconColor: Colors.grey,
                title: "Appointment Expired",
                subtitle:
                "This appointment request expired. Please book a new slot.",
              );
            }

            return const SizedBox.shrink();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final extra = _readExtra(context);

    final doctorId = extra["doctorId"] ?? "";
    final doctorName = extra["name"] ?? "Doctor";
    final doctorSpecialty = extra["specialty"] ?? "Specialist";

    _runExpiryCleanupOnce(doctorId);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;
    final subtitleColor =
    isDark ? AppColors.darkTextSecondary : AppColors.textMuted;
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor =
    isDark ? AppColors.darkBorder : AppColors.lightCardBorder;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: isDark ? 0 : 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.medicalTeal,
            size: 20,
          ),
          onPressed: () => _handleBack(context),
        ),
        title: Text(
          "Schedule Appointment",
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: 0.2,
          ),
        ),
      ),
      body: BlocConsumer<AppointmentCubit, AppointmentState>(
        listener: (context, state) {
          if (state is AppointmentBooked) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  "Request sent to doctor. Waiting for confirmation.",
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                backgroundColor: AppColors.medicalTeal,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            );
          }

          if (state is AppointmentError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.message.replaceAll("Exception:", "").trim(),
                ),
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            );

            context.read<AppointmentCubit>().reset();
          }
        },
        builder: (context, state) {
          final isBooked = state is AppointmentBooked;
          final isLoading = state is AppointmentLoading;
          final canConfirm = _selectedDate != null &&
              _selectedTime != null &&
              doctorId.trim().isNotEmpty;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDoctorHeader(
                        isDark: isDark,
                        name: doctorName,
                        specialty: doctorSpecialty,
                      ),
                      const SizedBox(height: 18),
                      _buildAppointmentStatusCard(
                        doctorId: doctorId,
                        doctorName: doctorName,
                        isDark: isDark,
                        cardColor: cardColor,
                        borderColor: borderColor,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                      ),
                      const SizedBox(height: 24),
                      _buildSectionTitle(
                        title: "Appointment Details",
                        subtitle: "Choose date and available 30-minute slot",
                        icon: Icons.event_note_rounded,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                      ),
                      const SizedBox(height: 14),
                      _buildPickerCard(
                        context: context,
                        isDark: isDark,
                        cardColor: cardColor,
                        borderColor: borderColor,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                        icon: Icons.calendar_month_rounded,
                        title: "Select Date",
                        label: _selectedDate == null
                            ? "Choose date from calendar"
                            : DateFormat('EEEE, d MMMM yyyy')
                            .format(_selectedDate!),
                        onTap: (isBooked || isLoading)
                            ? null
                            : () => _selectDate(context),
                      ),
                      const SizedBox(height: 18),
                      _buildSlotSection(
                        doctorId: doctorId,
                        isDark: isDark,
                        cardColor: cardColor,
                        borderColor: borderColor,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                        isBooked: isBooked,
                        isLoading: isLoading,
                      ),
                    ],
                  ),
                ),
              ),
              _buildBottomButton(
                context: context,
                isBooked: isBooked,
                isLoading: isLoading,
                canConfirm: canConfirm,
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                doctorId: doctorId,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDoctorHeader({
    required bool isDark,
    required String name,
    required String specialty,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
          colors: [
            Color(0xFF2EC4B6),
            Color(0xFF1B9AAA),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        color: isDark ? AppColors.darkSurface : null,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: AppColors.medicalTeal.withOpacity(0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(isDark ? 0.08 : 0.16),
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
                width: 1.4,
              ),
            ),
            child: CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white.withOpacity(0.15),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.18),
                    ),
                  ),
                  child: Text(
                    specialty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: AppColors.medicalTeal.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: AppColors.medicalTeal,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPickerCard({
    required BuildContext context,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required IconData icon,
    required String title,
    required String label,
    VoidCallback? onTap,
  }) {
    return _AnimatedPickerCard(
      isDark: isDark,
      cardColor: cardColor,
      borderColor: borderColor,
      titleColor: titleColor,
      subtitleColor: subtitleColor,
      icon: icon,
      title: title,
      label: label,
      enabled: onTap != null,
      onTap: onTap,
    );
  }

  Widget _buildSlotSection({
    required String doctorId,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required bool isBooked,
    required bool isLoading,
  }) {
    if (_selectedDate == null) {
      return _buildEmptySlotBox(
        cardColor: cardColor,
        borderColor: borderColor,
        titleColor: titleColor,
        subtitleColor: subtitleColor,
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _repo.bookedSlotsForDoctorDate(
        doctorId: doctorId,
        selectedDateLocal: _selectedDate!,
      ),
      builder: (context, snapshot) {
        final bookedKeys = <String>{};

        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data();
            final startAt = data["startAt"];

            if (startAt is Timestamp) {
              bookedKeys.add(_timestampToLocalTimeKey(startAt));
            }
          }
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: borderColor,
              width: 1.2,
            ),
            boxShadow: isDark
                ? []
                : [
              BoxShadow(
                color: Colors.black.withOpacity(0.035),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSlotHeader(
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
              const SizedBox(height: 16),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(
                      color: AppColors.medicalTeal,
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _slots.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.05,
                  ),
                  itemBuilder: (context, index) {
                    final slot = _slots[index];
                    final key = _timeKey(slot);

                    final isTaken = bookedKeys.contains(key);
                    final isPast = _isPastSlot(slot);
                    final isSelected = _selectedTime == slot;

                    final disabled =
                        isTaken || isPast || isBooked || isLoading;

                    return _SlotCard(
                      startLabel: _slotStartLabel(slot),
                      rangeLabel: _slotRangeLabel(slot),
                      isSelected: isSelected,
                      isTaken: isTaken,
                      isPast: isPast,
                      disabled: disabled,
                      onTap: disabled
                          ? null
                          : () {
                        setState(() {
                          _selectedTime = slot;
                        });
                      },
                    );
                  },
                ),
              const SizedBox(height: 16),
              _buildSlotLegend(subtitleColor: subtitleColor),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSlotHeader({
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Row(
      children: [
        Container(
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            color: AppColors.medicalTeal.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.schedule_rounded,
            color: AppColors.medicalTeal,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Available Time Slots",
                style: TextStyle(
                  color: titleColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 16.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                "30-minute sessions from 9:00 AM to 5:00 PM",
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySlotBox({
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: AppColors.medicalTeal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.access_time_filled_rounded,
              color: AppColors.medicalTeal,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Select Date First",
                  style: TextStyle(
                    color: titleColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Available 30-minute slots will appear after choosing a date.",
                  style: TextStyle(
                    color: subtitleColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.8,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotLegend({
    required Color subtitleColor,
  }) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _LegendItem(
          color: AppColors.medicalTeal,
          text: "Available",
          textColor: subtitleColor,
        ),
        _LegendItem(
          color: Colors.green,
          text: "Selected",
          textColor: subtitleColor,
        ),
        _LegendItem(
          color: Colors.grey,
          text: "Booked/Past",
          textColor: subtitleColor,
        ),
      ],
    );
  }

  Widget _buildBottomButton({
    required BuildContext context,
    required bool isBooked,
    required bool isLoading,
    required bool canConfirm,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required String doctorId,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border(
          top: BorderSide(
            color: borderColor,
            width: 1.1,
          ),
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 58,
        child: ElevatedButton(
          onPressed: (isBooked || isLoading || !canConfirm)
              ? null
              : () {
            final startAt = _selectedStartDateTime();

            context.read<AppointmentCubit>().bookAppointment(
              doctorId: doctorId,
              startAtLocal: startAt,
              durationMin: 30,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isLoading ? Colors.grey : AppColors.medicalTeal,
            disabledBackgroundColor:
            isDark ? Colors.grey.shade800 : Colors.grey.shade300,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: isLoading
              ? const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : Text(
            isBooked ? "REQUEST SENT" : "CONFIRM APPOINTMENT",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedPickerCard extends StatefulWidget {
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final IconData icon;
  final String title;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  const _AnimatedPickerCard({
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.icon,
    required this.title,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_AnimatedPickerCard> createState() => _AnimatedPickerCardState();
}

class _AnimatedPickerCardState extends State<_AnimatedPickerCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(
        0,
        _pressed ? -4 : 0,
        0,
      ),
      decoration: BoxDecoration(
        color: widget.cardColor,
        borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
        border: Border.all(
          color: _pressed
              ? AppColors.medicalTeal.withOpacity(0.65)
              : widget.borderColor,
          width: _pressed ? 1.4 : 1.2,
        ),
        boxShadow: widget.isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(_pressed ? 0.07 : 0.035),
            blurRadius: _pressed ? 18 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.enabled ? widget.onTap : null,
          borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
          onTapDown: widget.enabled
              ? (_) {
            setState(() {
              _pressed = true;
            });
          }
              : null,
          onTapCancel: widget.enabled
              ? () {
            setState(() {
              _pressed = false;
            });
          }
              : null,
          onTapUp: widget.enabled
              ? (_) {
            Future.delayed(const Duration(milliseconds: 120), () {
              if (mounted) {
                setState(() {
                  _pressed = false;
                });
              }
            });
          }
              : null,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: AppColors.medicalTeal.withOpacity(
                      widget.enabled ? 0.12 : 0.06,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.medicalTeal.withOpacity(
                        widget.enabled ? 0.20 : 0.08,
                      ),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.enabled
                        ? AppColors.medicalTeal
                        : widget.subtitleColor.withOpacity(0.45),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          color: widget.titleColor,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.label,
                        style: TextStyle(
                          color: widget.subtitleColor,
                          fontSize: 13.2,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.expand_more_rounded,
                  color: widget.enabled
                      ? AppColors.medicalTeal
                      : widget.subtitleColor.withOpacity(0.45),
                  size: 25,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotCard extends StatefulWidget {
  final String startLabel;
  final String rangeLabel;
  final bool isSelected;
  final bool isTaken;
  final bool isPast;
  final bool disabled;
  final VoidCallback? onTap;

  const _SlotCard({
    required this.startLabel,
    required this.rangeLabel,
    required this.isSelected,
    required this.isTaken,
    required this.isPast,
    required this.disabled,
    required this.onTap,
  });

  @override
  State<_SlotCard> createState() => _SlotCardState();
}

class _SlotCardState extends State<_SlotCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.disabled;

    final Color mainColor = widget.isSelected
        ? Colors.green
        : disabled
        ? Colors.grey
        : AppColors.medicalTeal;

    final Color bgColor = widget.isSelected
        ? Colors.green.withOpacity(0.14)
        : disabled
        ? Colors.grey.withOpacity(0.10)
        : AppColors.medicalTeal.withOpacity(0.10);

    final Color borderColor = widget.isSelected
        ? Colors.green.withOpacity(0.55)
        : disabled
        ? Colors.grey.withOpacity(0.22)
        : AppColors.medicalTeal.withOpacity(0.30);

    final IconData icon = widget.isSelected
        ? Icons.check_circle_rounded
        : widget.isTaken
        ? Icons.lock_rounded
        : widget.isPast
        ? Icons.history_rounded
        : Icons.schedule_rounded;

    final String statusText = widget.isSelected
        ? "Selected"
        : widget.isTaken
        ? "Booked"
        : widget.isPast
        ? "Past"
        : "Available";

    return AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled ? null : widget.onTap,
          borderRadius: BorderRadius.circular(18),
          onTapDown: disabled
              ? null
              : (_) {
            setState(() {
              _pressed = true;
            });
          },
          onTapCancel: disabled
              ? null
              : () {
            setState(() {
              _pressed = false;
            });
          },
          onTapUp: disabled
              ? null
              : (_) {
            Future.delayed(const Duration(milliseconds: 90), () {
              if (mounted) {
                setState(() {
                  _pressed = false;
                });
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: borderColor,
                width: widget.isSelected ? 1.5 : 1.1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  height: 32,
                  width: 32,
                  decoration: BoxDecoration(
                    color: mainColor.withOpacity(disabled ? 0.08 : 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: mainColor,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.startLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mainColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mainColor.withOpacity(0.78),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String text;
  final Color textColor;

  const _LegendItem({
    required this.color,
    required this.text,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 9,
          width: 9,
          decoration: BoxDecoration(
            color: color.withOpacity(0.8),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: textColor,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SimpleStatusCard extends StatelessWidget {
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _SimpleStatusCard({
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: iconColor.withOpacity(0.20),
              ),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: titleColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: subtitleColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.8,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmedSwipeChatCard extends StatefulWidget {
  final bool isDark;
  final String doctorName;
  final VoidCallback onOpenChat;

  const _ConfirmedSwipeChatCard({
    required this.isDark,
    required this.doctorName,
    required this.onOpenChat,
  });

  @override
  State<_ConfirmedSwipeChatCard> createState() =>
      _ConfirmedSwipeChatCardState();
}

class _ConfirmedSwipeChatCardState extends State<_ConfirmedSwipeChatCard> {
  double _dragX = 0;

  static const double _maxDrag = -135;

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragX += details.delta.dx;

      if (_dragX > 0) {
        _dragX = 0;
      }

      if (_dragX < _maxDrag) {
        _dragX = _maxDrag;
      }
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dragX <= -90) {
      widget.onOpenChat();
    }

    if (mounted) {
      setState(() {
        _dragX = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_dragX.abs() / _maxDrag.abs()).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF00BFA6),
            Color(0xFF007A8A),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: widget.isDark
            ? []
            : [
          BoxShadow(
            color: AppColors.medicalTeal.withOpacity(0.24),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.22),
                  ),
                ),
                child: const Icon(
                  Icons.lock_open_rounded,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Chat is Available",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "You can now start encrypted chat with ${widget.doctorName}.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.82),
                        fontWeight: FontWeight.w600,
                        fontSize: 12.8,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            child: Container(
              height: 58,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: Colors.white.withOpacity(0.24),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 18),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chat_bubble_rounded,
                              color: Colors.white.withOpacity(
                                0.45 + (progress * 0.45),
                              ),
                              size: 21,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "Open Chat",
                              style: TextStyle(
                                color: Colors.white.withOpacity(
                                  0.48 + (progress * 0.42),
                                ),
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 90),
                    curve: Curves.easeOut,
                    left: _dragX,
                    child: Container(
                      height: 58,
                      width: 220,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(19),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.keyboard_double_arrow_left_rounded,
                            color: AppColors.medicalTeal,
                            size: 25,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Swipe left to chat",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.medicalTeal,
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}