import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/core/utils/validators.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/inputs/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Form body with validation and a submit button.
///
/// Submitting validates and waits for [onSubmit]. On success it goes back and
/// shows [successMessage]; otherwise it shows the problem and stays open.
class AppForm extends StatefulWidget {
  const AppForm({
    required this.children,
    required this.onSubmit,
    required this.successMessage,
    super.key,
    this.submitText = 'Save',
  });

  final List<Widget> children;
  final Future<Result<Object?>> Function() onSubmit;
  final String successMessage;
  final String submitText;

  @override
  State<AppForm> createState() => _AppFormState();
}

class _AppFormState extends State<AppForm> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final result = await widget.onSubmit();
    if (!mounted) return;

    switch (result) {
      case Success():
        context.popOrFallback();
        MessengerService.showSuccess(widget.successMessage);
      case FailureResult(:final failure):
        setState(() => _isSaving = false);
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      // Not a ListView: that drops off-screen fields from validation.
      child: SingleChildScrollView(
        padding: AppInsets.allMd.copyWith(
          bottom: AppSpacing.md + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final child in widget.children) ...[child, Gap.v16],
            Gap.v8,
            AppButton(
              text: widget.submitText,
              isFullWidth: true,
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Short text, such as a name.
class NameField extends StatelessWidget {
  const NameField({
    required this.label,
    super.key,
    this.controller,
    this.initialValue,
    this.icon = Icons.edit_outlined,
    this.isRequired = true,
  });

  final String label;

  /// Use this or [initialValue], not both.
  final TextEditingController? controller;
  final String? initialValue;
  final IconData icon;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      initialValue: initialValue,
      labelText: label,
      prefixIcon: Icon(icon),
      textInputAction: TextInputAction.next,
      validator: isRequired ? Validators.required : null,
    );
  }
}

/// Optional longer text.
class NoteField extends StatelessWidget {
  const NoteField({super.key, this.controller, this.initialValue});

  /// Use this or [initialValue], not both.
  final TextEditingController? controller;
  final String? initialValue;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      initialValue: initialValue,
      labelText: 'Note (optional)',
      prefixIcon: const Icon(Icons.notes_rounded),
      maxLines: 2,
    );
  }
}

/// Amount in the main unit (rupees), filled from paise.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    this.label = 'Amount',
    this.controller,
    this.initialMinorUnits,
    this.allowZero = false,
    this.isRequired = true,
  });

  final String label;

  /// Holds text for [MoneyParser]. Use this or [initialMinorUnits], not both.
  final TextEditingController? controller;
  final int? initialMinorUnits;
  final bool allowZero;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    final initial = initialMinorUnits;

    return AppTextField(
      controller: controller,
      initialValue: initial == null ? null : MoneyParser.format(initial),
      labelText: label,
      prefixIcon: const Icon(Icons.payments_outlined),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      validator: (value) {
        if (!isRequired && (value ?? '').trim().isEmpty) return null;
        final amount = MoneyParser.tryParse(value ?? '');
        if (amount == null) return 'Enter an amount';
        if (amount == 0 && !allowZero) return 'Enter more than zero';
        return null;
      },
    );
  }
}

/// A whole number, such as a number of installments.
class CountField extends StatelessWidget {
  const CountField({
    required this.label,
    required this.controller,
    super.key,
    this.icon = Icons.format_list_numbered_rounded,
    this.validator,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;

  /// Receives `null` when the field is empty.
  final String? Function(int? count)? validator;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      labelText: label,
      prefixIcon: Icon(icon),
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      validator: (value) => validator?.call(int.tryParse(value ?? '')),
    );
  }
}

/// Dropdown for choosing one of [options]: texts to show, or ids when
/// [labelOf] is given.
class ChoiceField extends StatelessWidget {
  const ChoiceField({
    required this.label,
    required this.icon,
    required this.options,
    super.key,
    this.initialValue,
    this.labelOf,
    this.iconOf,
    this.onChanged,
    this.validator,
    this.helperText,
  });

  final String label;
  final IconData icon;
  final List<String> options;
  final String? initialValue;
  final String Function(String option)? labelOf;
  final IconData Function(String option)? iconOf;
  final ValueChanged<String?>? onChanged;

  /// An extra check for a chosen option.
  final String? Function(String option)? validator;

  /// Shown below the field.
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: options.contains(initialValue) ? initialValue : null,
      isExpanded: true,
      borderRadius: AppRadius.borderLg,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        helperText: helperText,
        helperMaxLines: 2,
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option,
            child: Row(
              children: [
                if (iconOf case final iconOf?) ...[
                  Icon(iconOf(option), size: 20),
                  Gap.h12,
                ],
                Expanded(
                  child: Text(
                    labelOf?.call(option) ?? option,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
      onChanged: onChanged ?? (_) {},
      validator: (value) =>
          value == null ? 'Please choose one' : validator?.call(value),
    );
  }
}

/// Date that opens the system date picker.
class DateField extends StatefulWidget {
  const DateField({
    required this.label,
    super.key,
    this.initialDate,
    this.firstDate,
    this.lastDate,
    this.onChanged,
  });

  final String label;
  final DateTime? initialDate;

  /// The first day that can be chosen. Must not be after [initialDate].
  final DateTime? firstDate;

  /// The last day that can be chosen. Must not be before [initialDate].
  final DateTime? lastDate;
  final ValueChanged<DateTime>? onChanged;

  @override
  State<DateField> createState() => _DateFieldState();
}

class _DateFieldState extends State<DateField> {
  late DateTime _date = widget.initialDate ?? DateTime.now();

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: widget.firstDate ?? DateTime(2000),
      lastDate: widget.lastDate ?? DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
    widget.onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadius.borderLg,
      onTap: _pick,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: const Icon(Icons.event_outlined),
        ),
        child: Text(context.date(_date)),
      ),
    );
  }
}

/// On/off row that keeps its own state.
class ToggleTile extends StatefulWidget {
  const ToggleTile({
    required this.title,
    super.key,
    this.subtitle,
    this.initialValue = false,
    this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool initialValue;
  final ValueChanged<bool>? onChanged;

  @override
  State<ToggleTile> createState() => _ToggleTileState();
}

class _ToggleTileState extends State<ToggleTile> {
  late bool _value = widget.initialValue;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(widget.title),
      subtitle: widget.subtitle == null ? null : Text(widget.subtitle!),
      value: _value,
      onChanged: (value) {
        setState(() => _value = value);
        widget.onChanged?.call(value);
      },
    );
  }
}
