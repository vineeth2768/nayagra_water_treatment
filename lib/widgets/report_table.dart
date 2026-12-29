import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

/// Where a column goes when [ReportTable] switches to its card layout.
enum ReportColumnRole { title, badge, field, actions }

class ReportColumn<T> {
  final String label;
  final Widget Function(T row) cell;

  /// Share of the free width this column gets in the table layout.
  final int flex;

  /// Fixed width in the table layout, for badges and buttons that can't wrap.
  final double? width;
  final ReportColumnRole role;

  const ReportColumn({
    required this.label,
    required this.cell,
    this.flex = 10,
    this.width,
    this.role = ReportColumnRole.field,
  });
}

/// A report that always fits the width it is given: a table when the columns
/// have room, otherwise one card per row. It never scrolls sideways.
class ReportTable<T> extends StatelessWidget {
  final List<T> rows;
  final List<ReportColumn<T>> columns;
  final Color? Function(T row)? rowColor;
  final Widget? footer;

  /// Narrowest space, at normal text size, where the table is still readable.
  final double minTableWidth;

  const ReportTable({
    super.key,
    required this.rows,
    required this.columns,
    this.rowColor,
    this.footer,
    this.minTableWidth = 900,
  });

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      // Drawn on top so the header and row colours don't cover the rounded border.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTable = constraints.maxWidth >= textScaler.scale(minTableWidth);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isTable) _buildHeader(textScaler),
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ColoredBox(
                  color: rowColor?.call(rows[i]) ?? Colors.transparent,
                  child: isTable ? _buildTableRow(rows[i], textScaler) : _buildCard(rows[i], textScaler),
                ),
              ],
              if (footer != null) ...[
                const Divider(height: 1),
                footer!,
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(TextScaler textScaler) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: _layoutColumns(
        textScaler,
        (column) => Text(
          column.label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }

  Widget _buildTableRow(T row, TextScaler textScaler) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: _layoutColumns(textScaler, (column) => column.cell(row)),
    );
  }

  Widget _layoutColumns(TextScaler textScaler, Widget Function(ReportColumn<T> column) build) {
    return Row(
      children: [
        for (var i = 0; i < columns.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          if (columns[i].width != null)
            SizedBox(
              width: textScaler.scale(columns[i].width!),
              child: Align(alignment: Alignment.centerLeft, child: build(columns[i])),
            )
          else
            Expanded(
              flex: columns[i].flex,
              child: Align(alignment: Alignment.centerLeft, child: build(columns[i])),
            ),
        ],
      ],
    );
  }

  Widget _buildCard(T row, TextScaler textScaler) {
    Iterable<ReportColumn<T>> withRole(ReportColumnRole role) => columns.where((c) => c.role == role);
    final fields = withRole(ReportColumnRole.field).toList();

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final column in withRole(ReportColumnRole.title)) Expanded(child: column.cell(row)),
                for (final column in withRole(ReportColumnRole.badge)) ...[
                  const SizedBox(width: _gap),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
                    child: column.cell(row),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final perLine = (constraints.maxWidth / textScaler.scale(125)).floor().clamp(1, 5);
              final width = ((constraints.maxWidth - _gap * (perLine - 1)) / perLine).floorToDouble();
              return Wrap(
                spacing: _gap,
                runSpacing: 10,
                children: [
                  for (final column in fields)
                    SizedBox(
                      width: width,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            column.label,
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          column.cell(row),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          for (final column in withRole(ReportColumnRole.actions)) ...[
            const SizedBox(height: 6),
            Align(alignment: Alignment.centerRight, child: column.cell(row)),
          ],
        ],
      ),
    );
  }
}
