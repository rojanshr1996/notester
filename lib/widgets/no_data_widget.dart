import 'package:flutter/material.dart';

class NoDataWidget extends StatelessWidget {
  final String title;
  final TextStyle? textStyle;

  const NoDataWidget({
    super.key,
    required this.title,
    this.textStyle,
  });
  @override
  Widget build(BuildContext context) {
    final style = textStyle ??
        TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface);
    return Center(
      child: Text(
        title,
        style: style,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class RefreshNoData extends StatelessWidget {
  final String title;
  final TextStyle? textStyle;

  const RefreshNoData({
    super.key,
    required this.title,
    this.textStyle,
  });
  @override
  Widget build(BuildContext context) {
    final style = textStyle ??
        TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface);
    return Stack(
      children: [
        ListView(),
        NoDataWidget(
          title: title,
          textStyle: style,
        ),
      ],
    );
  }
}
