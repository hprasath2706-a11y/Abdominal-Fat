import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_locale.dart';
import '../../core/clinic_bottom_nav.dart';
import '../../core/shimmer_loader.dart';
import '../../core/theme.dart';
import '../../core/whtr_logic.dart';
import '../../data/local_db.dart';
import '../../data/screening_model.dart';
import '../../data/supabase_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<ScreeningRecord> _records = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await SupabaseService.syncPendingScreenings();
      final local = await LocalScreeningDb.getAllLocal();
      List<ScreeningRecord> remote = [];
      try {
        remote = await SupabaseService.fetchRemoteHistory();
      } catch (_) {}

      final byId = <String, ScreeningRecord>{};
      for (final r in remote) {
        byId[r.clientUuid] = r;
      }
      for (final l in local) {
        byId.putIfAbsent(l.clientUuid, () => l);
      }
      final merged = byId.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      setState(() => _records = merged);
    } catch (e) {
      setState(() => _error = 'Could not load history: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.current();
    final chrono = _records.reversed.toList();
    double minY = 0.30;
    double maxY = 0.75;
    if (chrono.isNotEmpty) {
      final vals = chrono.map((e) => e.whtr);
      minY = math.min(0.30, vals.reduce(math.min) - 0.05);
      maxY = math.max(0.75, vals.reduce(math.max) + 0.08);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: ClinicBottomNav(
        activeTab: ClinicTab.history,
        onRefresh: _load,
      ),
      drawer: ClinicDrawer(
        activeTab: ClinicTab.history,
        onRefresh: _load,
      ),
      appBar: ClinicTopBar(
        title: s.myHistory,
        onRefresh: _load,
        extraActions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.sync)),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const HistorySkeletonLoader()
            : _error != null
                ? Center(child: Text(_error!))
                : _records.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(s.noScreeningsYet),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 180,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: ClinicColors.card,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'WHtR Trend (Target < 0.50)',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14),
                                  ),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: LineChart(
                                      LineChartData(
                                        minY: minY,
                                        maxY: maxY,
                                        clipData: const FlClipData.all(),
                                        gridData: const FlGridData(show: true),
                                        titlesData:
                                            const FlTitlesData(show: false),
                                        extraLinesData: ExtraLinesData(
                                          horizontalLines: [
                                            HorizontalLine(
                                              y: 0.50,
                                              color: ClinicColors.primary,
                                              dashArray: [6, 4],
                                              strokeWidth: 1.5,
                                            ),
                                          ],
                                        ),
                                        lineBarsData: [
                                          LineChartBarData(
                                            spots: [
                                              for (int i = 0;
                                                  i < chrono.length;
                                                  i++)
                                                FlSpot(i.toDouble(),
                                                    chrono[i].whtr),
                                            ],
                                            isCurved: true,
                                            color: ClinicColors.primary,
                                            barWidth: 3,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            Expanded(
                              child: ListView.separated(
                                itemCount: _records.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final r = _records[i];
                                  return Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: ClinicColors.card,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${r.whtr.toStringAsFixed(2)} · ${_localizedBand(r.band, s)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700),
                                              ),
                                              Text(
                                                DateFormat('dd MMM yyyy, hh:mm a')
                                                    .format(
                                                        r.createdAt.toLocal()),
                                                style: const TextStyle(
                                                    fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (!r.synced) ...[
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 7, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: ClinicColors.increasedRisk
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  s.pendingSync,
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: ClinicColors
                                                        .increasedRisk,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                            ],
                                            Icon(
                                              r.synced
                                                  ? Icons.cloud_done
                                                  : Icons.cloud_off,
                                              size: 18,
                                              color: r.synced
                                                  ? ClinicColors.healthy
                                                  : ClinicColors.increasedRisk,
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              width: 12,
                                              height: 12,
                                              decoration: BoxDecoration(
                                                color: r.band.color,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
      ),
    );
  }

  String _localizedBand(WhtrBand band, AppStrings s) {
    switch (band) {
      case WhtrBand.belowRange:
        return s.bandBelowRange;
      case WhtrBand.healthy:
        return s.bandHealthy;
      case WhtrBand.increasedRisk:
        return s.bandIncreased;
      case WhtrBand.highRisk:
        return s.bandHigh;
    }
  }
}
