import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';

/// Smooth fade + slide-up entrance animation for cards
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int delayMs;

  const FadeSlideIn({super.key, required this.child, this.delayMs = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 450 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Owner Dashboard: Collection Goal Ring + Interactive Pie Chart
class OwnerAnalyticsCard extends StatefulWidget {
  final double collectedRent;
  final double expectedRent;
  final double waterExpense;
  final double maintenanceExpense;
  final bool isMarathi;

  const OwnerAnalyticsCard({
    super.key,
    required this.collectedRent,
    required this.expectedRent,
    required this.waterExpense,
    required this.maintenanceExpense,
    required this.isMarathi,
  });

  @override
  State<OwnerAnalyticsCard> createState() => _OwnerAnalyticsCardState();
}

class _OwnerAnalyticsCardState extends State<OwnerAnalyticsCard> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final m = widget.isMarathi;
    final pendingRent = (widget.expectedRent - widget.collectedRent).clamp(0.0, double.infinity);
    final progress = widget.expectedRent > 0
        ? (widget.collectedRent / widget.expectedRent).clamp(0.0, 1.0)
        : 0.0;

    final hasChartData = widget.collectedRent > 0 ||
        pendingRent > 0 ||
        widget.waterExpense > 0 ||
        widget.maintenanceExpense > 0;

    final sections = <PieChartSectionData>[];
    if (widget.collectedRent > 0) {
      sections.add(_buildSection(0, widget.collectedRent, Colors.green, '₹${widget.collectedRent.toStringAsFixed(0)}'));
    }
    if (pendingRent > 0) {
      sections.add(_buildSection(1, pendingRent, Colors.orange, '₹${pendingRent.toStringAsFixed(0)}'));
    }
    if (widget.waterExpense > 0) {
      sections.add(_buildSection(2, widget.waterExpense, Colors.blue, '₹${widget.waterExpense.toStringAsFixed(0)}'));
    }
    if (widget.maintenanceExpense > 0) {
      sections.add(_buildSection(3, widget.maintenanceExpense, Colors.teal, '₹${widget.maintenanceExpense.toStringAsFixed(0)}'));
    }

    return FadeSlideIn(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m ? 'मासिक वसुली व खर्च (Overview)' : 'Monthly Collection & Overview',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  // Animated Collection Goal Ring
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, val, _) => SizedBox(
                      width: 92,
                      height: 92,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: val,
                            strokeWidth: 10,
                            backgroundColor: Colors.grey.shade200,
                            color: val >= 1.0 ? Colors.green : Colors.indigo,
                            strokeCap: StrokeCap.round,
                          ),
                          Center(
                            child: Text(
                              '${(val * 100).toStringAsFixed(0)}%',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m ? 'भाडे वसुली ध्येय' : 'Rent Collection Goal',
                          style: const TextStyle(color: Colors.black54, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${widget.collectedRent.toStringAsFixed(0)} / ₹${widget.expectedRent.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          m
                              ? 'बाकी भाडे: ₹${pendingRent.toStringAsFixed(0)}'
                              : 'Pending Rent: ₹${pendingRent.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: pendingRent > 0 ? Colors.orange.shade800 : Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hasChartData) ...[
                const Divider(height: 28),
                SizedBox(
                  height: 155,
                  child: Row(
                    children: [
                      Expanded(
                        child: PieChart(
                          PieChartData(
                            pieTouchData: PieTouchData(
                              touchCallback: (event, response) {
                                setState(() {
                                  if (!event.isInterestedForInteractions ||
                                      response == null ||
                                      response.touchedSection == null) {
                                    _touchedIndex = -1;
                                    return;
                                  }
                                  _touchedIndex = response.touchedSection!.touchedSectionIndex;
                                });
                              },
                            ),
                            sectionsSpace: 3,
                            centerSpaceRadius: 28,
                            sections: sections,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _legendDot(Colors.green, m ? 'जमा भाडे' : 'Collected Rent'),
                          _legendDot(Colors.orange, m ? 'बाकी भाडे' : 'Pending Rent'),
                          _legendDot(Colors.blue, m ? 'पाणी टँकर' : 'Water Tanker'),
                          _legendDot(Colors.teal, m ? 'देखभाल' : 'Maintenance'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  PieChartSectionData _buildSection(int idx, double value, Color color, String label) {
    final isTouched = _touchedIndex == idx;
    return PieChartSectionData(
      color: color,
      value: value,
      title: isTouched ? label : '',
      radius: isTouched ? 52 : 42,
      titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

/// Tenant Dashboard: Payment Completion Ring + Dues Breakdown Pie Chart
class TenantAnalyticsCard extends StatelessWidget {
  final double paidThisMonth;
  final double rentDue;
  final double lightDue;
  final double waterDue;
  final double maintenanceDue;
  final bool isMarathi;

  const TenantAnalyticsCard({
    super.key,
    required this.paidThisMonth,
    required this.rentDue,
    required this.lightDue,
    required this.waterDue,
    required this.maintenanceDue,
    required this.isMarathi,
  });

  @override
  Widget build(BuildContext context) {
    final m = isMarathi;
    final totalRemaining = rentDue + lightDue + waterDue + maintenanceDue;
    final totalCycle = paidThisMonth + totalRemaining;
    final progress = totalCycle > 0 ? (paidThisMonth / totalCycle).clamp(0.0, 1.0) : 1.0;

    final sections = <PieChartSectionData>[];
    if (rentDue > 0) sections.add(PieChartSectionData(color: Colors.indigo, value: rentDue, title: '', radius: 36));
    if (lightDue > 0) sections.add(PieChartSectionData(color: Colors.amber, value: lightDue, title: '', radius: 36));
    if (waterDue > 0) sections.add(PieChartSectionData(color: Colors.blue, value: waterDue, title: '', radius: 36));
    if (maintenanceDue > 0) sections.add(PieChartSectionData(color: Colors.teal, value: maintenanceDue, title: '', radius: 36));
    if (sections.isEmpty) {
      sections.add(PieChartSectionData(color: Colors.green, value: 1, title: '', radius: 36));
    }

    return FadeSlideIn(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Animated Payment Completion Ring
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: progress),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, val, _) => SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: val,
                        strokeWidth: 8,
                        backgroundColor: Colors.grey.shade200,
                        color: val >= 1.0 ? Colors.green : Colors.indigo,
                        strokeCap: StrokeCap.round,
                      ),
                      Center(
                        child: Text(
                          '${(val * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m ? 'मासिक पेमेंट स्थिती' : 'Payment Progress',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      totalRemaining <= 0
                          ? (m ? 'सर्व देय पूर्ण झाले ✓' : 'All dues cleared ✓')
                          : (m
                              ? 'बाकी: ₹${totalRemaining.toStringAsFixed(0)}'
                              : 'Remaining: ₹${totalRemaining.toStringAsFixed(0)}'),
                      style: TextStyle(
                        color: totalRemaining <= 0 ? Colors.green.shade700 : Colors.orange.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 82,
                height: 82,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 18,
                    sections: sections,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}