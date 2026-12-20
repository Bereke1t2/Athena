import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

Future<T?> showAthenaSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  bool scrollable = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => AthenaSheet(title: title, scrollable: scrollable, child: builder(ctx)),
  );
}

class AthenaSheet extends StatelessWidget {
  const AthenaSheet({super.key, required this.title, required this.child, this.scrollable = true});

  final String title;
  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final body = scrollable ? SingleChildScrollView(child: child) : child;
    return Padding(
      padding: EdgeInsets.only(
        left: AthenaSpace.lg,
        right: AthenaSpace.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AthenaSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.title),
          const SizedBox(height: AthenaSpace.lg),
          Flexible(child: body),
        ],
      ),
    );
  }
}
