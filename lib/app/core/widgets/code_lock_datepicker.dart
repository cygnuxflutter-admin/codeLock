import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DatePicker extends StatefulWidget {
  DatePicker({
    Key? key,
    this.controller,
    required this.titleText,
    required this.hintText,
    this.validator,
    this.enabled,
  }) : super(key: key);

  final TextEditingController? controller;
  final String titleText;
  final String hintText;
  final String? Function(String?)? validator;
  bool? enabled;

  @override
  State<DatePicker> createState() => _DatePickerState();
}

class _DatePickerState extends State<DatePicker> {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: FormField<String>(
        initialValue: widget.controller?.text,
        validator: widget.validator,
        builder: (FormFieldState<String> state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.titleText,
                style: FieldLook.label,
              ),
              const SizedBox(height: FieldLook.labelGap),
              FieldBox(
                hasError: state.hasError,
                child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            textAlignVertical: TextAlignVertical.center,
                            controller: widget.controller,
                            cursorColor: CodeLockColor.accentVibrant,
                            enabled: widget.enabled,
                            style: FieldLook.text,
                            decoration: FieldLook.input(widget.hintText),
                            onChanged: (_) => detectOnTap(),
                            readOnly: true,
                            onTap: () async {
                              detectOnTap();
                              DateTime? pickedDate = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2101),
                                builder: (BuildContext context, Widget? child) {
                                  return Theme(
                                    data: CodeLockColor.isDark
                                        ? ThemeData.dark().copyWith(
                                            colorScheme: ColorScheme.dark(
                                              primary:
                                                  CodeLockColor.accentVibrant,
                                              onPrimary: Colors.white,
                                              surface:
                                                  CodeLockColor.bgGradientStart,
                                              onSurface: Colors.white,
                                            ),
                                            dialogBackgroundColor:
                                                CodeLockColor.bgGradientEnd,
                                          )
                                        : ThemeData.light().copyWith(
                                            colorScheme: ColorScheme.light(
                                              primary:
                                                  CodeLockColor.accentVibrant,
                                              onPrimary: Colors.white,
                                              surface:
                                                  CodeLockColor.bgGradientStart,
                                              onSurface: Colors.black,
                                            ),
                                            dialogBackgroundColor:
                                                CodeLockColor.bgGradientEnd,
                                          ),
                                    child: child!,
                                  );
                                },
                              );

                              if (pickedDate != null) {
                                String formattedDate = DateFormat('dd-MMM-yyyy')
                                    .format(pickedDate);
                                setState(() {
                                  widget.controller!.text = formattedDate;
                                });
                                state.didChange(formattedDate);
                              }
                            },
                          ),
                        ),
                        Icon(
                          Icons.calendar_today,
                          size: 20,
                          color: CodeLockColor.white.withOpacity(0.7),
                        ),
                      ],
                ),
              ),
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0, left: 4.0),
                  child: Text(
                    state.errorText!,
                    style: const TextStyle(
                      color: Color(0xFFFF6B6B),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
