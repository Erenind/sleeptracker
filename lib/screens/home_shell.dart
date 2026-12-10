import 'package:flutter/material.dart';

import '../data/sleep_csv_exporter.dart';
import '../data/sleep_repository.dart';
import '../models/sleep_record.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'dashboard_page.dart';
import 'history_page.dart';
import 'insights_page.dart';
import 'record_form_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({required this.repository, super.key});

  final SleepRepository repository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  List<SleepRecord> _records = const [];
  bool _loading = true;
  bool _exporting = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  Future<void> _loadRecords() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final records = await widget.repository.getRecords();
      if (!mounted) return;
      setState(() {
        _records = records;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _openRecordForm({SleepRecord? record, DateTime? date}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => RecordFormPage(
          repository: widget.repository,
          record: record,
          initialDate: date,
        ),
      ),
    );
    if (changed == true) {
      await _loadRecords();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('睡眠记录已更新')));
      }
    }
  }

  void _openToday() {
    final today = dateOnly(DateTime.now());
    SleepRecord? todayRecord;
    for (final record in _records) {
      if (isSameDate(record.recordDate, today)) {
        todayRecord = record;
        break;
      }
    }
    _openRecordForm(record: todayRecord, date: today);
  }

  Future<void> _exportCsv() async {
    if (_records.isEmpty || _exporting) return;
    setState(() => _exporting = true);
    try {
      final target = await SleepCsvExporter.save(_records);
      if (!mounted || target == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            target.startsWith('content://') ? 'CSV 已导出' : 'CSV 已导出：$target',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('导出失败：$error')));
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 760;
        final pages = [
          DashboardPage(
            records: _records,
            loading: _loading,
            error: _error,
            onRefresh: _loadRecords,
            onAddToday: _openToday,
            onEdit: (record) => _openRecordForm(record: record),
            onExport: _exportCsv,
            exporting: _exporting,
            onShowHistory: () => setState(() => _selectedIndex = 1),
          ),
          HistoryPage(
            records: _records,
            loading: _loading,
            error: _error,
            onRefresh: _loadRecords,
            onAdd: _openToday,
            onEdit: (record) => _openRecordForm(record: record),
            onExport: _exportCsv,
            exporting: _exporting,
          ),
          InsightsPage(
            records: _records,
            loading: _loading,
            onRefresh: _loadRecords,
            onAdd: _openToday,
          ),
        ];

        return Scaffold(
          body: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      extended: constraints.maxWidth >= 1120,
                      minExtendedWidth: 210,
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) {
                        setState(() => _selectedIndex = index);
                      },
                      labelType: constraints.maxWidth >= 1120
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      leading: _RailBrand(
                        extended: constraints.maxWidth >= 1120,
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.space_dashboard_outlined),
                          selectedIcon: Icon(Icons.space_dashboard_rounded),
                          label: Text('概览'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.calendar_month_outlined),
                          selectedIcon: Icon(Icons.calendar_month_rounded),
                          label: Text('记录'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.insights_outlined),
                          selectedIcon: Icon(Icons.insights_rounded),
                          label: Text('分析'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: IndexedStack(
                        index: _selectedIndex,
                        children: pages,
                      ),
                    ),
                  ],
                )
              : SafeArea(
                  key: const ValueKey('mobile-content-safe-area'),
                  bottom: false,
                  child: IndexedStack(index: _selectedIndex, children: pages),
                ),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.space_dashboard_outlined),
                      selectedIcon: Icon(Icons.space_dashboard_rounded),
                      label: '概览',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month_rounded),
                      label: '记录',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.insights_outlined),
                      selectedIcon: Icon(Icons.insights_rounded),
                      label: '分析',
                    ),
                  ],
                ),
          floatingActionButton: _selectedIndex != 0
              ? FloatingActionButton(
                  onPressed: _openToday,
                  tooltip: '记录睡眠',
                  child: const Icon(Icons.add_rounded),
                )
              : null,
        );
      },
    );
  }
}

class _RailBrand extends StatelessWidget {
  const _RailBrand({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 24, 14, 32),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.bedtime_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),
          if (extended) ...[
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '眠迹',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'SLEEP NOTES',
                  style: TextStyle(
                    color: Color(0xFF9BB0B9),
                    fontSize: 9,
                    letterSpacing: 1.3,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
