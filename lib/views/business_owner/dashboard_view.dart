import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/report_controller.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_helpers.dart';
import 'costume_management_view.dart';
import '../customer/profile_view.dart';

class DashboardView extends StatefulWidget {
  final Function(int) onTabChange;

  const DashboardView({super.key, required this.onTabChange});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final ReportController _reportController = ReportController();
  List<TransactionModel> _transactions = [];
  bool _isRequestsCardDismissed = false;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final bizId =
        auth.currentBusiness?.businessId ?? 'biz_${auth.currentUser?.userId}';

    final txns = await _reportController.getBusinessTransactions(bizId);
    if (mounted) {
      setState(() {
        _transactions = txns;
      });
    }
  }

  void _openReports() => widget.onTabChange(4);

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final inventoryProv = Provider.of<InventoryProvider>(context);

    final bizName = auth.currentBusiness?.businessName ?? 'Resemble Boutique';
    final firstName = auth.currentUser?.fullName.trim().split(' ').first;
    final ownerName = firstName == null || firstName.isEmpty
        ? 'there'
        : firstName;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final costumes = inventoryProv.businessCostumes;
    final reservations = inventoryProv.businessReservations;

    // Report metrics calculation
    final metrics = _reportController.generateReportMetrics(
      reservations: reservations,
      transactions: _transactions,
      costumes: costumes,
    );

    final totalRevenue = metrics['totalRevenue'] as double;
    final activeRentals = metrics['activeRentals'] as int;
    final pendingRequests = metrics['pendingRequests'] as int;
    final completedRentals = metrics['completedRentals'] as int;
    final pendingDateChanges = inventoryProv.pendingDateChangeRequests.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const darkPeachIcon = Color(0xFFFFBE98);
    const darkMintIcon = Color(0xFF82D6AE);
    const darkLavenderIcon = Color(0xFFD3BCFC);

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(
        title: Text(bizName),
        actions: [
          IconButton(
            tooltip: 'Business owner settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ProfileView()));
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadTransactions,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $ownerName.',
                style: context.appTypography.heading2,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Keep every entrance running smoothly.',
                style: context.appTypography.bodySecondary,
              ),
              const SizedBox(height: AppDimensions.lg),

              // Dashboard Header Card
              Container(
                padding: const EdgeInsets.all(AppDimensions.lg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.appPalette.primaryDark,
                      context.appPalette.primary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                  boxShadow: [
                    BoxShadow(
                      color: context.appPalette.primary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL REVENUE EARNED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: context.appPalette.textLight.withValues(
                          alpha: 0.78,
                        ),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Text(
                      CurrencyFormatter.format(totalRevenue),
                      style: context.appTypography.heading1.copyWith(
                        color: context.appPalette.textLight,
                        fontSize: 30,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      'Revenue generated from $completedRentals completed rental transactions',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.appPalette.textLight.withValues(
                          alpha: 0.78,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // KPI Grid: Active Rentals, Pending Requests, Inventory, Completed
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Pending Requests',
                      count: '$pendingRequests',
                      icon: Icons.pending_actions_rounded,
                      color: isDark
                          ? darkPeachIcon
                          : context.appPalette.statusPending,
                      onTap: () => widget.onTabChange(2), // Reservations tab
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Active Rentals',
                      count: '$activeRentals',
                      icon: Icons.checkroom_rounded,
                      color: isDark
                          ? darkMintIcon
                          : context.appPalette.statusActiveRental,
                      onTap: () => widget.onTabChange(2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),

              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Total Costumes',
                      count: '${costumes.length}',
                      icon: Icons.inventory_2_rounded,
                      color: isDark
                          ? darkLavenderIcon
                          : context.appPalette.primary,
                      onTap: () => widget.onTabChange(1), // Inventory tab
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Completed Rentals',
                      count: '$completedRentals',
                      icon: Icons.task_alt_rounded,
                      color: isDark
                          ? darkLavenderIcon
                          : context.appPalette.secondary,
                      onTap: _openReports,
                    ),
                  ),
                ],
              ),
              if (!_isRequestsCardDismissed) ...[
                const SizedBox(height: AppDimensions.lg),
                _buildRentalRequestsCard(
                  context: context,
                  pendingDateChanges: pendingDateChanges,
                  isDark: isDark,
                ),
              ],
              const SizedBox(height: AppDimensions.xl),

              // Quick Actions
              Text('Quick Operations', style: context.appTypography.heading3),
              const SizedBox(height: AppDimensions.sm),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Add Costume'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CostumeManagementView(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.bar_chart_rounded, size: 20),
                      label: const Text('View Reports'),
                      onPressed: _openReports,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xl),

              // Recent Transactions Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Transactions',
                    style: context.appTypography.heading3,
                  ),
                  TextButton(
                    onPressed: _openReports,
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xs),

              // Recent Transactions List
              if (_transactions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppDimensions.xl),
                  decoration: BoxDecoration(
                    color: context.appPalette.card,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: context.appPalette.border),
                  ),
                  child: Center(
                    child: Text(
                      'No recorded transactions yet. Approved rentals with recorded payment will appear here.',
                      textAlign: TextAlign.center,
                      style: context.appTypography.caption,
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _transactions.take(4).length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final txn = _transactions[index];
                    return Container(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: context.appPalette.card,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: context.appPalette.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppDimensions.sm),
                                decoration: BoxDecoration(
                                  color: context.appPalette.primarySubtle,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.receipt_long_rounded,
                                  color: context.appPalette.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.md),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    txn.paymentReference,
                                    style: context.appTypography.heading3
                                        .copyWith(fontSize: 13),
                                  ),
                                  Text(
                                    DateHelpers.formatDateTime(
                                      txn.transactionDate,
                                    ),
                                    style: context.appTypography.caption,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            '+${CurrencyFormatter.format(txn.amount)}',
                            style: context.appTypography.price.copyWith(
                              color: context.appPalette.statusActiveRental,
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

  Widget _buildRentalRequestsCard({
    required BuildContext context,
    required int pendingDateChanges,
    required bool isDark,
  }) {
    final surfaceColor = isDark
        ? const Color(0xFF302439)
        : context.appPalette.card;
    final borderColor = isDark
        ? const Color(0xFF514058)
        : context.appPalette.border;
    final primaryTextColor = isDark
        ? const Color(0xFFF4EEF6)
        : context.appPalette.textPrimary;
    final secondaryTextColor = isDark
        ? const Color(0xFFBEB0C7)
        : context.appPalette.textSecondary;
    final buttonGradient = isDark
        ? const LinearGradient(
            colors: [Color(0xFF62468C), Color(0xFF874567)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          )
        : context.appPalette.brandGradient;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.lg),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppDimensions.xs + 2),
                decoration: BoxDecoration(
                  color: (isDark
                          ? const Color(0xFFD3BCFC)
                          : context.appPalette.primary)
                      .withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(
                  Icons.date_range_rounded,
                  size: 20,
                  color: isDark
                      ? const Color(0xFFD3BCFC)
                      : context.appPalette.primary,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  'Rental requests',
                  style: context.appTypography.heading3.copyWith(
                    color: primaryTextColor,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Dismiss rental requests card',
                onPressed: () {
                  setState(() => _isRequestsCardDismissed = true);
                },
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: secondaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            pendingDateChanges > 0
                ? '$pendingDateChanges pending date-change ${pendingDateChanges == 1 ? 'request' : 'requests'} awaiting owner approval.'
                : 'No pending date-change requests right now.',
            style: context.appTypography.bodySecondary.copyWith(
              color: secondaryTextColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: buttonGradient,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              ),
              child: ElevatedButton(
                onPressed: () => widget.onTabChange(2),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                  ),
                ),
                child: const Text(
                  'Review requests',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String count,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? const Color(0xFF241D2D)
        : context.appPalette.card;
    final borderColor = isDark
        ? const Color(0xFF514058)
        : context.appPalette.border;
    final countColor = isDark
        ? const Color(0xFFF4EEF6)
        : context.appPalette.textPrimary;
    final labelColor = isDark
        ? const Color(0xFFBEB0C7)
        : context.appPalette.textMuted;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.lg),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: context.appPalette.shadow,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppDimensions.xs + 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.16 : 0.12),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 12,
                  color: labelColor,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              count,
              style: context.appTypography.heading1.copyWith(
                fontSize: 24,
                color: countColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: context.appTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
