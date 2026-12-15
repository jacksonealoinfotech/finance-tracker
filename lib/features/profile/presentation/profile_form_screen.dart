import 'package:finanace_tracker/core/responsive/app_sizes.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/inputs/app_text_field.dart';
import 'package:finanace_tracker/core/widgets/scaffold/app_scaffold.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Collects the user's details on first launch, and edits them afterwards.
class ProfileFormScreen extends StatefulWidget {
  const ProfileFormScreen({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late AppCurrency _currency;
  Occupation? _occupation;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileCubit>().state;
    _nameController = TextEditingController(text: profile?.name);
    _currency = profile?.currency ?? AppCurrency.inr;
    _occupation = profile?.occupation;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter your name';
    if (name.length > 50) return 'Use 50 characters or fewer';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final result = await context.read<ProfileCubit>().save(
      UserProfile(
        name: _nameController.text.trim(),
        currency: _currency,
        occupation: _occupation!,
      ),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    switch (result) {
      case Success():
        if (widget.isEditing) {
          context.popOrFallback();
        } else {
          const HomeRoute().go(context);
        }
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: widget.isEditing
          ? AppBar(title: const Text('Edit profile'))
          : null,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxFormWidth),
          child: Form(
            key: _formKey,
            // Not a ListView: that drops off-screen fields from validation.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.isEditing) ...[
                    Gap.v24,
                    Text(
                      'Tell us about you',
                      style: context.text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Gap.v8,
                    Text(
                      'Your details stay on this device.',
                      style: context.text.bodyLarge?.copyWith(
                        color: context.colors.outline,
                      ),
                    ),
                    Gap.v32,
                  ],
                  AppTextField(
                    controller: _nameController,
                    labelText: 'Your name',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.done,
                    validator: _validateName,
                  ),
                  // Later in the preferences, where it also asks about accounts.
                  if (!widget.isEditing) ...[
                    Gap.v24,
                    DropdownButtonFormField<AppCurrency>(
                      initialValue: _currency,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Currency',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      items: [
                        for (final currency in AppCurrency.values)
                          DropdownMenuItem(
                            value: currency,
                            child: Text(
                              '${currency.label} (${currency.symbol.trim()})',
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _currency = value ?? _currency),
                    ),
                  ],
                  Gap.v24,
                  FormField<Occupation>(
                    initialValue: _occupation,
                    validator: (value) =>
                        value == null ? 'Please choose one' : null,
                    builder: (field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('I am a…', style: context.text.titleMedium),
                        Gap.v12,
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final occupation in Occupation.values)
                              ChoiceChip(
                                avatar: Icon(_iconFor(occupation)),
                                showCheckmark: false,
                                label: Text(occupation.label),
                                selected: field.value == occupation,
                                onSelected: (_) {
                                  _occupation = occupation;
                                  field.didChange(occupation);
                                },
                              ),
                          ],
                        ),
                        if (field.errorText case final error?) ...[
                          Gap.v8,
                          Text(
                            error,
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Gap.v32,
                  AppButton(
                    text: widget.isEditing ? 'Save' : 'Continue',
                    isFullWidth: true,
                    isLoading: _isSaving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconFor(Occupation occupation) => switch (occupation) {
    Occupation.student => Icons.school_outlined,
    Occupation.employee => Icons.badge_outlined,
    Occupation.businessOwner => Icons.storefront_outlined,
    Occupation.freelancer => Icons.laptop_mac_outlined,
    Occupation.homemaker => Icons.home_outlined,
    Occupation.retired => Icons.beach_access_outlined,
    Occupation.other => Icons.person_outline_rounded,
  };
}
