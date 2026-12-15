import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:flutter/material.dart';

/// Standard full-screen page: title, working back button and centred content.
class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.body,
    super.key,
    this.actions,
    this.floatingActionButton,
    this.isTab = false,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  /// Bottom navigation tabs have no back button.
  final bool isTab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: isTab
            ? null
            // Goes home when the page was opened directly, e.g. from a link.
            : BackButton(onPressed: () => context.popOrFallback()),
        title: Text(title),
        actions: actions,
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: body,
          ),
        ),
      ),
    );
  }
}

/// Scrolling page content with standard spacing between [children].
class PageList extends StatelessWidget {
  const PageList({required this.children, super.key, this.hasFab = false});

  final List<Widget> children;

  /// Adds space at the end so the floating button never covers content.
  final bool hasFab;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        hasFab ? 96 : AppSpacing.lg,
      ),
      itemCount: children.length,
      separatorBuilder: (_, _) => Gap.v16,
      itemBuilder: (_, index) => children[index],
    );
  }
}
