import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:bottom_picker/bottom_picker.dart';
import 'package:bottom_picker/resources/arrays.dart';
import 'package:easy_localization/easy_localization.dart';

class SimplifiedDatePicker extends StatefulWidget {
  final Function(DateTime) onDateSelected;
  final DateTime? initialDate;
  final String label;

  const SimplifiedDatePicker({
    super.key,
    required this.onDateSelected,
    this.initialDate,
    required this.label,
  });

  @override
  _SimplifiedDatePickerState createState() => _SimplifiedDatePickerState();
}

class _SimplifiedDatePickerState extends State<SimplifiedDatePicker> {
  DateTime? selectedDate;
  String displayText = 'user_info.select_date'.tr();

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null) {
      selectedDate = widget.initialDate;
      displayText = DateFormat('dd/MM/yyyy').format(widget.initialDate!);
    }
  }

  void _showDatePicker(BuildContext context) {
    // Calcul de la date maximale (aujourd'hui)
    final now = DateTime.now();

    // Calcul de la date minimale (100 ans en arrière)
    final minDate = DateTime(now.year - 100, now.month, now.day);

    // Valeur initiale pour le picker
    final initialDate = selectedDate ?? DateTime(now.year - 20, 1, 1);

    BottomPicker.date(
      // Utilisez pickerTitle au lieu de title
      pickerTitle: Text(
        'user_info.date_of_birth'.tr(),
        style: context.h4.copyWith(
          color: Colors.white,
        ),
      ),
      backgroundColor:
          Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E1E1E) : Colors.grey[100]!,
      closeIconColor: AppThemeSystem.tertiaryColor,
      bottomPickerTheme: BottomPickerTheme.orange,
      initialDateTime: initialDate,
      maxDateTime: now, // Empêche les dates futures
      minDateTime: minDate, // Limite à 100 ans en arrière
      pickerTextStyle: context.body1.copyWith(
        color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
      ),
      // Au lieu de buttonText, utilisez buttonContent
      buttonContent: Text(
        'user_info.confirm'.tr(),
        style: context.button.copyWith(
          color: Colors.white,
        ),
      ),
      buttonSingleColor: AppThemeSystem.primaryColor,
      dateOrder: DatePickerDateOrder.dmy, // Format jour/mois/année
      gradientColors: Theme.of(context).brightness == Brightness.dark
          ? [
              Colors.grey[800]!.withValues(alpha: 0.8),
              Colors.grey[900]!.withValues(alpha: 0.8),
            ]
          : [
              Colors.grey[100]!.withValues(alpha: 0.95),
              Colors.grey[200]!.withValues(alpha: 0.95),
            ],
      onSubmit: (date) {
        setState(() {
          selectedDate = date as DateTime;
          displayText = DateFormat('dd/MM/yyyy').format(selectedDate!);
        });

        // Notifier le contrôleur
        widget.onDateSelected(selectedDate!);
      },
      height: MediaQuery.of(context).size.height * 0.35,
      dismissable: true,
    ).show(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: context.body1.copyWith(
            color: context.secondaryTextColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: context.elementSpacing * 0.5),
        GestureDetector(
          onTap: () => _showDatePicker(context),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: context.horizontalPadding,
              vertical: context.elementSpacing,
            ),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.8),
              borderRadius: context.borderRadius(BorderRadiusType.medium),
              border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  displayText,
                  style: context.body1.copyWith(
                    color: selectedDate != null
                        ? context.primaryTextColor
                        : context.secondaryTextColor,
                  ),
                ),
                Icon(
                  Icons.event,
                  color: AppThemeSystem.primaryColor,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
