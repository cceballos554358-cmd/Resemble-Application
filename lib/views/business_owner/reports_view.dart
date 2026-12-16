import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../controllers/report_controller.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../services/report_pdf_service.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/constants.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_helpers.dart';
import '../shared/widgets/empty_state.dart';

class ReportsView extends StatefulWidget {
  const ReportsView({super.key});

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  final ReportController _reportController = ReportController();
  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  bool _isExportingPdf = false;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final bizId =
        auth.currentBusiness?.businessId ?? 'biz_${auth.currentUser?.userId}';

    setState(() => _isLoading = true);
    final txns = await _reportController.getBusinessTransactions(bizId);
    if (mounted) {
      setState(() {
        _transactions = txns;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryProv = Provider.of<InventoryProvider>(context);
    final costumes = inventoryProv.businessCostumes;
    final reservations = inventoryProv.businessReservations;

    final metrics = _reportController.generateReportMetrics(
      reservations: reservations,
      transactions: _transactions,
      costumes: costumes,
    );

    final totalRevenue = metrics['totalRevenue'] as double;
    final completedRentals = metrics['completedRentals'] as int;
    final topRented =
        metrics['topRentedCostumes'] as List<MapEntry<String, int>>;
    final weekdayMap = metrics['weekdayRevenue'] as Map<int, double>;
    final businessName =
        Provider.of<AuthProvider>(context).currentBusiness?.businessName ??
        'Resemble Boutique';

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(title: const Text('Sales Reports')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTransactions,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: _isExportingPdf
                            ? null
                            : () => _exportPdf(
                                businessName: businessName,
                                metrics: metrics,
                                inventoryCount: costumes.length,
                              ),
                        icon: _isExportingPdf
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(
                          _isExportingPdf ? 'Preparing PDF...' : 'Export PDF',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Summary Banner
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.lg),
                      decoration: BoxDecoration(
                        color: context.appPalette.card,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: context.appPalette.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildReportStat(
                            'Earned Revenue',
                            CurrencyFormatter.formatCompact(totalRevenue),
                            context.appPalette.statusActiveRental,
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: context.appPalette.border,
                          ),
                          _buildReportStat(
                            'Completed',
                            '$completedRentals rentals',
                            context.appPalette.primary,
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: context.appPalette.border,
                          ),
                          _buildReportStat(
                            'Total Bookings',
                            '${reservations.length}',
                            context.appPalette.secondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xl),

                    // Weekly Revenue Bar Chart
                    Text(
                      'Weekly Revenue Trends (₱)',
                      style: context.appTypography.heading3,
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Text(
                      'Revenue earned by day of the week from verified transactions',
                      style: context.appTypography.caption,
                    ),
                    const SizedBox(height: AppDimensions.md),

                    Container(
                      height: 220,
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                      decoration: BoxDecoration(
                        color: context.appPalette.card,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: context.appPalette.border),
                      ),
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY:
                              (weekdayMap.values.fold<double>(
                                        0,
                                        (max, v) => v > max ? v : max,
                                      ) *
                                      1.25)
                                  .clamp(1000, 100000),
                          barTouchData: BarTouchData(enabled: true),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, meta) {
                                  const days = [
                                    'M',
                                    'T',
                                    'W',
                                    'T',
                                    'F',
                                    'S',
                                    'S',
                                  ];
                                  final idx = val.toInt() - 1;
                                  if (idx >= 0 && idx < days.length) {
                                    return Text(
                                      days[idx],
                                      style: context.appTypography.caption,
                                    );
                                  }
                                  return const Text('');
                                },
                              ),
                            ),
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(7, (i) {
                            final dayNum = i + 1;
                            final amount = weekdayMap[dayNum] ?? 0.0;
                            return BarChartGroupData(
                              x: dayNum,
                              barRods: [
                                BarChartRodData(
                                  toY: amount,
                                  color: amount > 0
                                      ? context.appPalette.primary
                                      : context.appPalette.border,
                                  width: 16,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xl),

                    // Most Rented Costumes
                    Text(
                      'Most Rented Costumes',
                      style: context.appTypography.heading3,
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    if (topRented.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(AppDimensions.lg),
                        decoration: BoxDecoration(
                          color: context.appPalette.card,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                          border: Border.all(color: context.appPalette.border),
                        ),
                        child: Center(
                          child: Text(
                            'Rental volume will be tracked once reservations are approved and fulfilled.',
                            style: context.appTypography.caption,
                          ),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: context.appPalette.card,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                          border: Border.all(color: context.appPalette.border),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: topRented.take(5).length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = topRented[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    context.appPalette.primarySubtle,
                                child: Text(
                                  '#${index + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: context.appPalette.primary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              title: Text(
                                item.key,
                                style: context.appTypography.heading3,
                              ),
                              trailing: Text(
                                '${item.value} rented',
                                style: context.appTypography.body.copyWith(
                                  color: context.appPalette.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: AppDimensions.xl),

                    // Transaction History
                    Text(
                      'Full Transaction History',
                      style: context.appTypography.heading3,
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    if (_transactions.isEmpty)
                      const EmptyState(
                        icon: Icons.receipt_long_rounded,
                        title: 'No Transactions',
                        message:
                            'Paid reservations will produce verifiable records in this ledger.',
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _transactions.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppDimensions.sm),
                        itemBuilder: (context, index) {
                          final txn = _transactions[index];
                          final reservationReference =
                              txn.reservationId.length > 8
                              ? txn.reservationId.substring(0, 8)
                              : txn.reservationId;
                          return Container(
                            padding: const EdgeInsets.all(AppDimensions.md),
                            decoration: BoxDecoration(
                              color: context.appPalette.card,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusMd,
                              ),
                              border: Border.all(
                                color: context.appPalette.border,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        txn.paymentReference,
                                        style: context.appTypography.heading3,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${txn.paymentMethod} • ${DateHelpers.formatShort(txn.transactionDate)}',
                                        style: context.appTypography.caption,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${PaymentStatus.getLabel(txn.paymentStatus)} • Reservation $reservationReference',
                                        style: context.appTypography.caption,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.sm),
                                Text(
                                  CurrencyFormatter.format(txn.amount),
                                  style: context.appTypography.price.copyWith(
                                    color:
                                        context.appPalette.statusActiveRental,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _exportPdf({
    required String businessName,
    required Map<String, dynamic> metrics,
    required int inventoryCount,
  }) async {
    setState(() => _isExportingPdf = true);
    try {
      final generatedAt = DateTime.now();
      final pdfBytes = await ReportPdfService.generateBusinessReport(
        businessName: businessName,
        generatedAt: generatedAt,
        totalRevenue: metrics['totalRevenue'] as double,
        totalReservations: metrics['totalReservations'] as int,
        completedRentals: metrics['completedRentals'] as int,
        activeRentals: metrics['activeRentals'] as int,
        pendingRequests: metrics['pendingRequests'] as int,
        inventoryCount: inventoryCount,
        topRentedCostumes:
            metrics['topRentedCostumes'] as List<MapEntry<String, int>>,
        weekdayRevenue: metrics['weekdayRevenue'] as Map<int, double>,
        transactions: _transactions,
      );
      await Printing.layoutPdf(
        name:
            'resemble_report_${generatedAt.year}'
            '${generatedAt.month.toString().padLeft(2, '0')}'
            '${generatedAt.day.toString().padLeft(2, '0')}_'
            '${generatedAt.hour.toString().padLeft(2, '0')}'
            '${generatedAt.minute.toString().padLeft(2, '0')}'
            '${generatedAt.second.toString().padLeft(2, '0')}.pdf',
        onLayout: (_) async => pdfBytes,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to prepare PDF report: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Widget _buildReportStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: context.appTypography.heading2.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: context.appTypography.caption),
      ],
    );
  }
}
