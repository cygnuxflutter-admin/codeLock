import 'dart:ui';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/password_strength_helper.dart';
import 'package:code_lock/services/clipboard_service.dart';
import 'package:code_lock/widget/password_generator_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PassTextField extends StatefulWidget {
  PassTextField({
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

  @override
  State<PassTextField> createState() => _PassTextFieldState();
}

class _PassTextFieldState extends State<PassTextField> {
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
    final strength = PasswordStrengthHelper.checkStrength(currentText);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: FormField<String>(
        initialValue: widget.controller?.text,
        validator: widget.validator,
        builder: (FormFieldState<String> state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  if (widget.enabled == true && currentText.isNotEmpty)
                    Text(
                      strength.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: strength.color,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.only(left: 16, right: 6),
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
                                color: CodeLockColor.accentVibrant.withOpacity(0.15),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : [],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            focusNode: _focusNode,
                            textAlignVertical: TextAlignVertical.center,
                            controller: widget.controller,
                            keyboardType: widget.keyboardType,
                            inputFormatters: widget.inputFormatters,
                            maxLength: widget.maxLength,
                            buildCounter: widget.maxLength != null
                                ? (context, {required currentLength, required isFocused, maxLength}) => null
                                : null,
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
                              contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            onChanged: (val) {
                              state.didChange(val);
                              setState(() {});
                              detectOnTap();
                            },
                          ),
                        ),

                        // Password Generator icon (when in Edit/Add mode)
                        if (widget.enabled == true)
                          IconButton(
                            tooltip: "Generate Password",
                            onPressed: () {
                              detectOnTap();
                              PasswordGeneratorSheet.show(
                                context,
                                onSelectPassword: (newPass) {
                                  widget.controller?.text = newPass;
                                  state.didChange(newPass);
                                  setState(() {});
                                },
                              );
                            },
                            icon: Icon(
                              Icons.vpn_key_rounded,
                              color: CodeLockColor.accentVibrant,
                              size: 20,
                            ),
                          ),

                        // 1-Tap Copy button
                        if (currentText.isNotEmpty)
                          IconButton(
                            tooltip: "Copy Password",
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
                              color: CodeLockColor.white.withOpacity(0.7),
                              size: 19,
                            ),
                          ),

                        // Visibility toggle
                        IconButton(
                          onPressed: () {
                            setState(() {
                              detectOnTap();
                              widget.obscureText = !widget.obscureText;
                            });
                          },
                          icon: Icon(
                            widget.obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: CodeLockColor.white.withOpacity(0.6),
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Live Password Strength Bar when enabled
              if (widget.enabled == true && currentText.isNotEmpty) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: strength.percent,
                    minHeight: 3.5,
                    backgroundColor: CodeLockColor.white.withOpacity(0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(strength.color),
                  ),
                ),
              ],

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
