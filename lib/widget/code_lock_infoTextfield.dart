import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/services/clipboard_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Info_textField extends StatefulWidget {
  Info_textField({
    Key? key,
    this.controller,
    required this.titleText,
    required this.hintText,
    required this.keyboardType,
    this.validator,
    this.enabled,
    required this.obscureText,
    this.inputFormatters,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
  }) : super(key: key);

  final TextEditingController? controller;
  final String titleText;
  final String hintText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  bool? enabled;
  bool obscureText;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final TextCapitalization textCapitalization;

  @override
  State<Info_textField> createState() => _Info_textFieldState();
}

class _Info_textFieldState extends State<Info_textField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String currentText = widget.controller?.text ?? '';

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
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: CodeLockColor.white.withOpacity(0.85),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: CodeLockColor.glassBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: state.hasError
                          ? CodeLockColor.accentRose
                          : (_focusNode.hasFocus
                              ? CodeLockColor.accentVibrant
                              : CodeLockColor.glassBorder),
                      width: state.hasError || _focusNode.hasFocus ? 1.5 : 1.2,
                    ),
                    boxShadow: _focusNode.hasFocus
                        ? [
                            BoxShadow(
                              color:
                                  CodeLockColor.accentVibrant.withOpacity(0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            )
                          ]
                        : [],
                  ),
                  child: Row(
                    crossAxisAlignment:
                        widget.keyboardType == TextInputType.multiline
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: TextField(
                          focusNode: _focusNode,
                          textAlignVertical:
                              widget.keyboardType == TextInputType.multiline
                                  ? TextAlignVertical.top
                                  : TextAlignVertical.center,
                          controller: widget.controller,
                          keyboardType: widget.keyboardType,
                          textCapitalization: widget.textCapitalization,
                          inputFormatters: widget.inputFormatters,
                          maxLength: widget.maxLength,
                          buildCounter: widget.maxLength != null
                              ? (context,
                                      {required currentLength,
                                      required isFocused,
                                      maxLength}) =>
                                  null
                              : null,
                          maxLines:
                              widget.keyboardType == TextInputType.multiline
                                  ? null
                                  : 1,
                          minLines:
                              widget.keyboardType == TextInputType.multiline
                                  ? 3
                                  : 1,
                          cursorColor: CodeLockColor.accentVibrant,
                          enabled: widget.enabled,
                          obscureText: widget.obscureText,
                          style: TextStyle(
                            color: CodeLockColor.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: widget.hintText,
                            hintStyle: TextStyle(
                              color: CodeLockColor.white.withOpacity(0.4),
                              fontSize: 15,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onChanged: (val) {
                            state.didChange(val);
                            setState(() {});
                            detectOnTap();
                          },
                        ),
                      ),
                      if (currentText.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(
                            top: widget.keyboardType == TextInputType.multiline
                                ? 8.0
                                : 0.0,
                          ),
                          child: IconButton(
                            tooltip: "Copy",
                            onPressed: () {
                              detectOnTap();
                              ClipboardService.instance.copyWithAutoClear(
                                context,
                                text: currentText,
                                label: widget.titleText,
                              );
                            },
                            icon: Icon(
                              Icons.copy_rounded,
                              color: CodeLockColor.white.withOpacity(0.65),
                              size: 18,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 6.0, left: 6.0),
                  child: Text(
                    state.errorText!,
                    style: TextStyle(
                      color: CodeLockColor.accentRose,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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
