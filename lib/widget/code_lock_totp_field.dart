import 'dart:async';
import 'dart:ui';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/services/clipboard_service.dart';
import 'package:code_lock/services/totp_helper.dart';
import 'package:flutter/material.dart';

/// Displays either an editable 2FA Secret Key input (with live code preview)
/// or a live ticking 6-digit TOTP authenticator card with countdown & copy.
class TotpFieldCard extends StatefulWidget {
  const TotpFieldCard({
    Key? key,
    this.controller,
    required this.titleText,
    required this.hintText,
    this.enabled = true,
    this.validator,
    this.autoTick = true,
  }) : super(key: key);

  final TextEditingController? controller;
  final String titleText;
  final String hintText;
  final bool enabled;
  final String? Function(String?)? validator;
  final bool autoTick;

  @override
  State<TotpFieldCard> createState() => _TotpFieldCardState();
}

class _TotpFieldCardState extends State<TotpFieldCard> {
  final FocusNode _focusNode = FocusNode();
  Timer? _ticker;
  bool _obscureSecret = true;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
    if (widget.autoTick) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secretText = widget.controller?.text ?? '';
    final liveCode = TotpHelper.generateTotp(secretText);
    final remaining = TotpHelper.remainingSeconds();
    final progress = remaining / 30.0;

    if (!widget.enabled) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.titleText,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: CodeLockColor.white.withValues(alpha: 0.85),
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: CodeLockColor.glassBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: CodeLockColor.accentVibrant.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                  child: liveCode != null
                      ? Row(
                          children: [
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: progress,
                                    strokeWidth: 3,
                                    backgroundColor: CodeLockColor.white
                                        .withValues(alpha: 0.12),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      remaining <= 5
                                          ? CodeLockColor.accentRose
                                          : CodeLockColor.accentVibrant,
                                    ),
                                  ),
                                  Text(
                                    '$remaining',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: CodeLockColor.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    TotpHelper.formatCode(liveCode),
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2.0,
                                      color: CodeLockColor.accentVibrant,
                                    ),
                                  ),
                                  Text(
                                    'Refreshes in ${remaining}s',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: CodeLockColor.white
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copy 2FA Code',
                              onPressed: () {
                                detectOnTap();
                                ClipboardService.instance.copyWithAutoClear(
                                  context,
                                  text: liveCode,
                                  label: widget.titleText,
                                );
                              },
                              icon: Icon(
                                Icons.copy_rounded,
                                color: CodeLockColor.accentVibrant,
                                size: 20,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          secretText.isEmpty ? 'Not configured' : 'Invalid 2FA key',
                          style: TextStyle(
                            color: CodeLockColor.white.withValues(alpha: 0.6),
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: FormField<String>(
        initialValue: widget.controller?.text,
        validator: (val) {
          final text = val?.trim() ?? '';
          if (text.isNotEmpty && !TotpHelper.isValidSecret(text)) {
            return 'Enter a valid Base32 secret or otpauth:// URI';
          }
          if (widget.validator != null) {
            return widget.validator!(val);
          }
          return null;
        },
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
                      color: CodeLockColor.white.withValues(alpha: 0.85),
                      letterSpacing: 0.3,
                    ),
                  ),
                  if (liveCode != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color:
                            CodeLockColor.accentVibrant.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Live: ${TotpHelper.formatCode(liveCode)} (${remaining}s)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: CodeLockColor.accentVibrant,
                        ),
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
                        width:
                            state.hasError || _focusNode.hasFocus ? 1.5 : 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            focusNode: _focusNode,
                            controller: widget.controller,
                            obscureText: _obscureSecret,
                            cursorColor: CodeLockColor.accentVibrant,
                            style: TextStyle(
                              color: CodeLockColor.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              hintText: widget.hintText.isNotEmpty
                                  ? widget.hintText
                                  : 'Paste Base32 secret (e.g. JBSWY3DPEHPK3PXP)',
                              hintStyle: TextStyle(
                                color:
                                    CodeLockColor.white.withValues(alpha: 0.4),
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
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
                        IconButton(
                          onPressed: () {
                            detectOnTap();
                            setState(() => _obscureSecret = !_obscureSecret);
                          },
                          icon: Icon(
                            _obscureSecret
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: CodeLockColor.white.withValues(alpha: 0.6),
                            size: 20,
                          ),
                        ),
                      ],
                    ),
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
