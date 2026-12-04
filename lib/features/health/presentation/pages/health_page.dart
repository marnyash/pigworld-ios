import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../shared/components/bottom_navigation.dart';
import '../../../../shared/widgets/pig_world_icon.dart';
import '../../../../security/authorization/roles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../herd/domain/entities/animal.dart';
import '../../../herd/presentation/pages/pig_profile_details_page.dart';
import '../../../herd/presentation/providers/herd_provider.dart';
import '../../domain/entities/health_record.dart';
import '../providers/health_providers.dart';
import '../widgets/health_overview_card.dart';
import '../widgets/health_alerts_section.dart';
import '../widgets/vaccination_schedule_section.dart';
import '../widgets/treatment_records_section.dart';
import '../widgets/veterinary_visits_section.dart';
import '../widgets/health_analytics_section.dart';
import '../widgets/add_health_record_page.dart';

class HealthPage extends ConsumerStatefulWidget {
  const HealthPage({this.initialTypeFilter = 'all', super.key});

  final String initialTypeFilter;

  @override
  ConsumerState<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends ConsumerState<HealthPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late String _typeFilter;

  @override
  void initState() {
    super.initState();
    _typeFilter = widget.initialTypeFilter;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTypeFilter == 'all' ? 0 : 1,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(healthTypeFilterProvider.notifier).state =
            widget.initialTypeFilter;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).valueOrNull?.user.role;
    final canManageRecords = const {
      UserRole.farmOwner,
      UserRole.farmManager,
    }.contains(role);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PigWorldIcon(switch (widget.initialTypeFilter) {
              'medication' => 'syringe',
              'deworming' => 'syringe',
              'mortality' => 'sick-pig',
              _ => 'health',
            }, size: 24),
            const SizedBox(width: 8),
            Text(switch (widget.initialTypeFilter) {
              'medication' => 'Medication Records',
              'deworming' => 'Deworming Records',
              'mortality' => 'Mortality Records',
              _ => 'Health Management',
            }),
          ],
        ),
        leading: IconButton(
          tooltip: 'Open menu',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => navigationScaffoldKey.currentState?.openDrawer(),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Records'),
              Tab(text: 'Analytics'),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Overview Tab
          _buildOverviewTab(context, ref),
          // Records Tab
          _buildRecordsTab(context, ref, canManageRecords),
          // Analytics Tab
          _buildAnalyticsTab(context, ref),
        ],
      ),
      floatingActionButton: canManageRecords
          ? FloatingActionButton.extended(
              onPressed: () => _openAddHealthRecordPage(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Record'),
            )
          : null,
    );
  }

  void _showPigInfo(BuildContext context, Animal animal) {
    final records = ref.read(healthRecordsProvider).valueOrNull ?? const [];
    final pigRecords = records.where((record) => record.pigId == animal.id).toList();
    pigRecords.sort((a, b) => b.visitDate.compareTo(a.visitDate));

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PigProfileDetailsPage(
          animal: animal,
          sections: pigRecords.isEmpty
              ? const []
              : [
                  PigProfileSection(
                    title: 'Health History',
                    details: [
                      for (final record in pigRecords) ...[
                        PigProfileValue(
                          label: '${record.type} · ${record.status}',
                          value: record.visitDate.toString().split(' ').first,
                        ),
                        if (record.diagnosis?.trim().isNotEmpty == true)
                          PigProfileValue(
                            label: 'Diagnosis',
                            value: record.diagnosis!,
                          ),
                        if (record.medication?.trim().isNotEmpty == true)
                          PigProfileValue(
                            label: 'Medication',
                            value: record.medication!,
                          ),
                      ],
                    ],
                  ),
                ],
        ),
      ),
    );
  }

  Widget _buildPigInfoGrid(BuildContext context, WidgetRef ref) {
    final herd = ref.watch(herdProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.pagePadding,
        AppDimensions.spacingMedium,
        AppDimensions.pagePadding,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pigs', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppDimensions.spacingMedium),
          herd.when(
            data: (animals) {
              if (animals.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacingLarge),
                    child: Text(
                      'No pigs found in the herd',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                );
              }

              final rowCount = (animals.length / 2).ceil();
              final gridHeight = rowCount * 166 + (rowCount - 1) * 10;
              return SizedBox(
                height: gridHeight.toDouble(),
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: animals.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        mainAxisExtent: 166,
                      ),
                  itemBuilder: (context, index) => _PigInfoCard(
                    animal: animals[index],
                    onTap: () => _showPigInfo(context, animals[index]),
                  ),
                ),
              );
            },
            loading: () => const SizedBox(
              height: 166,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingLarge),
                child: Text(
                  'Could not load pigs: $error',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(
    BuildContext context,
    WidgetRef ref,
  ) => RefreshIndicator(
    onRefresh: () => ref.refresh(healthRecordsProvider.future),
    child: ListView(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.pagePadding,
        AppDimensions.pagePadding,
        AppDimensions.pagePadding,
        100,
      ),
      children: [
        // Health Status Overview Cards
        _buildHealthOverview(ref),
        const SizedBox(height: AppDimensions.spacingLarge),

        // Health Alerts Section
        Text('Health Alerts', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppDimensions.spacingMedium),
        const HealthAlertsSection(),
        const SizedBox(height: AppDimensions.spacingLarge),

        // Vaccination Schedule
        Text(
          'Vaccination Schedule',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppDimensions.spacingMedium),
        const VaccinationScheduleSection(),
        const SizedBox(height: AppDimensions.spacingLarge),

        // Treatment Records
        Text(
          'Treatment Records',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppDimensions.spacingMedium),
        const TreatmentRecordsSection(),
        const SizedBox(height: AppDimensions.spacingLarge),

        // Veterinary Visits
        Text(
          'Veterinary Visits',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppDimensions.spacingMedium),
        const VeterinaryVisitsSection(),
      ],
    ),
  );

  Widget _buildRecordsTab(
    BuildContext context,
    WidgetRef ref,
    bool canManageRecords,
  ) => RefreshIndicator(
    onRefresh: () => ref.refresh(healthRecordsProvider.future),
    child: Column(
      children: [
        // Search and Filter Bar
        Padding(
          padding: const EdgeInsets.all(AppDimensions.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search field
              TextField(
                onChanged: (value) {
                  ref.read(healthSearchProvider.notifier).state = value;
                },
                decoration: InputDecoration(
                  hintText: 'Search by pig ID or diagnosis...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radius),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingMedium),
              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All Types',
                      isSelected: _typeFilter == 'all',
                      onSelected: () {
                        setState(() => _typeFilter = 'all');
                        ref.read(healthTypeFilterProvider.notifier).state =
                            'all';
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Vaccination',
                      isSelected: _typeFilter == 'vaccination',
                      onSelected: () {
                        setState(() => _typeFilter = 'vaccination');
                        ref.read(healthTypeFilterProvider.notifier).state =
                            'vaccination';
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Treatment',
                      isSelected: _typeFilter == 'treatment',
                      onSelected: () {
                        setState(() => _typeFilter = 'treatment');
                        ref.read(healthTypeFilterProvider.notifier).state =
                            'treatment';
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Deworming',
                      isSelected: _typeFilter == 'deworming',
                      onSelected: () {
                        setState(() => _typeFilter = 'deworming');
                        ref.read(healthTypeFilterProvider.notifier).state =
                            'deworming';
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Medication',
                      isSelected: _typeFilter == 'medication',
                      onSelected: () {
                        setState(() => _typeFilter = 'medication');
                        ref.read(healthTypeFilterProvider.notifier).state =
                            'medication';
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Mortality',
                      isSelected: _typeFilter == 'mortality',
                      onSelected: () {
                        setState(() => _typeFilter = 'mortality');
                        ref.read(healthTypeFilterProvider.notifier).state =
                            'mortality';
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Lifecycle',
                      isSelected: _typeFilter == 'lifecycle',
                      onSelected: () {
                        setState(() => _typeFilter = 'lifecycle');
                        ref.read(healthTypeFilterProvider.notifier).state =
                            'lifecycle';
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Pigs and Health Records
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildPigInfoGrid(context, ref)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.pagePadding,
                    AppDimensions.spacingLarge,
                    AppDimensions.pagePadding,
                    AppDimensions.spacingMedium,
                  ),
                  child: Text(
                    'Health Records',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              ref.watch(filteredHealthRecordsProvider).when(
                data: (records) {
                  if (records.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.health_and_safety_outlined,
                              size: 64,
                              color: AppColors.mutedText,
                            ),
                            const SizedBox(height: AppDimensions.spacingMedium),
                            Text(
                              'No health records found',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.pagePadding,
                      0,
                      AppDimensions.pagePadding,
                      100,
                    ),
                    sliver: SliverList.separated(
                      itemCount: records.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppDimensions.spacingMedium),
                      itemBuilder: (context, index) => _HealthRecordCard(
                        record: records[index],
                        onEdit: canManageRecords
                            ? () => _openEditHealthRecordPage(
                                context,
                                records[index],
                              )
                            : null,
                        onDelete: canManageRecords
                            ? () => _deleteHealthRecord(context, records[index])
                            : null,
                      ),
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: AppDimensions.spacingMedium),
                        Text(
                          'Failed to load records',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppDimensions.spacingSmall),
                        Text(
                          error.toString(),
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildAnalyticsTab(BuildContext context, WidgetRef ref) =>
      const HealthAnalyticsSection();

  Widget _buildHealthOverview(WidgetRef ref) {
    return ref
        .watch(healthOverviewProvider)
        .when(
          data: (stats) => GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: AppDimensions.spacingMedium,
            mainAxisSpacing: AppDimensions.spacingMedium,
            // The overview cards contain an icon, value, and label. Giving
            // them a little more height prevents their content from clipping
            // on narrow phone screens.
            childAspectRatio: 0.85,
            children: [
              HealthOverviewCard(
                label: 'Healthy Pigs',
                value: stats['healthy']?.toString() ?? '0',
                icon: Icons.favorite,
                assetName: 'health',
                color: AppColors.success,
              ),
              HealthOverviewCard(
                label: 'Sick Pigs',
                value: stats['sick']?.toString() ?? '0',
                icon: Icons.local_hospital,
                assetName: 'sick-pig',
                color: AppColors.warning,
              ),
              HealthOverviewCard(
                label: 'Vaccinated',
                value: stats['vaccinated']?.toString() ?? '0',
                icon: Icons.vaccines,
                assetName: 'syringe1',
                color: AppColors.info,
              ),
              HealthOverviewCard(
                label: 'Vaccinations Due',
                value: stats['vaccinations_due']?.toString() ?? '0',
                icon: Icons.notifications_active,
                assetName: 'Task-Due',
                color: AppColors.aqua,
              ),
              HealthOverviewCard(
                label: 'Under Treatment',
                value: stats['under_treatment']?.toString() ?? '0',
                icon: Icons.medical_services_outlined,
                assetName: 'under-treatment',
                color: AppColors.violet,
              ),
            ],
          ),
          loading: () => GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: AppDimensions.spacingMedium,
            mainAxisSpacing: AppDimensions.spacingMedium,
            childAspectRatio: 0.85,
            children: List.generate(
              4,
              (index) =>
                  const Card(child: Center(child: CircularProgressIndicator())),
            ),
          ),
          error: (error, stackTrace) => Card(
            color: AppColors.dangerContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingMedium),
              child: Text(
                'Failed to load health overview',
                style: TextStyle(color: AppColors.danger),
              ),
            ),
          ),
        );
  }

  Future<void> _openAddHealthRecordPage(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => AddHealthRecordPage(
            initialType: widget.initialTypeFilter == 'medication'
                ? 'treatment'
                : widget.initialTypeFilter == 'all'
                ? 'treatment'
                : widget.initialTypeFilter,
            onSubmit: (data) =>
                ref.read(healthRecordsProvider.notifier).addRecord(data),
          ),
        ),
      );

  Future<void> _openEditHealthRecordPage(
    BuildContext context,
    HealthRecord record,
  ) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) => AddHealthRecordPage(
        initialType: record.type,
        initialRecord: record,
        onSubmit: (data) => ref
            .read(healthRecordsProvider.notifier)
            .updateRecord(record.id, data),
      ),
    ),
  );

  Future<void> _deleteHealthRecord(
    BuildContext context,
    HealthRecord record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete health record?'),
        content: Text('Remove the record for pig ${record.pigId}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(healthRecordsProvider.notifier).deleteRecord(record.id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete the health record.')),
        );
      }
    }
  }
}

// Filter Chip Widget
class _PigInfoCard extends StatelessWidget {
  const _PigInfoCard({required this.animal, required this.onTap});

  final Animal animal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = animal.name?.trim().isNotEmpty == true
        ? animal.name!.trim()
        : animal.tag;
    final status = animal.status.trim().isEmpty ? 'active' : animal.status;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.pigPink,
                  child: Icon(
                    Icons.pets_outlined,
                    size: 20,
                    color: AppColors.deepGreen,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        animal.tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${animal.type.isEmpty ? 'Pig' : animal.type} · ${animal.sex.isEmpty ? 'unknown' : animal.sex}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (animal.weightKg != null) ...[
              const SizedBox(height: 4),
              Text(
                '${animal.weightKg} kg',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const Spacer(),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _PigStatusChip(
                  label: status == 'active' ? 'Healthy' : status,
                  isHealthy: status == 'active',
                ),
                if (animal.isPregnant)
                  const _PigStatusChip(label: 'Pregnant', isHealthy: true),
              ],
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _PigStatusChip extends StatelessWidget {
  const _PigStatusChip({required this.label, required this.isHealthy});

  final String label;
  final bool isHealthy;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: isHealthy
          ? AppColors.successContainer
          : AppColors.warningContainer,
      borderRadius: BorderRadius.circular(AppDimensions.radius),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: isHealthy ? AppColors.success : AppColors.warning,
      ),
    ),
  );
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: isSelected,
    onSelected: (_) => onSelected(),
    selectedColor: AppColors.primaryGreen,
    labelStyle: TextStyle(
      color: isSelected ? AppColors.inverseText : AppColors.text,
    ),
  );
}

// Health Record Card Widget
class _HealthRecordCard extends StatelessWidget {
  final HealthRecord record;
  final VoidCallback? onEdit;
  final Future<void> Function()? onDelete;

  const _HealthRecordCard({
    required this.record,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AppDimensions.spacingMedium),
    child: ListTile(
      leading: Icon(
        _getTypeIcon(record.type),
        color: _getTypeColor(record.type),
        size: 32,
      ),
      title: Text(
        'Pig ${record.pigId}',
        style: Theme.of(context).textTheme.labelLarge,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          if (record.diagnosis != null) Text('Diagnosis: ${record.diagnosis}'),
          Text(
            'Date: ${record.visitDate.toString().split(' ')[0]}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      isThreeLine: true,
      trailing: onEdit == null && onDelete == null
          ? null
          : PopupMenuButton(
              itemBuilder: (context) => [
                if (onEdit != null)
                  PopupMenuItem(onTap: onEdit, child: const Text('Edit')),
                if (onDelete != null)
                  PopupMenuItem(
                    onTap: () {
                      onDelete?.call();
                    },
                    child: const Text(
                      'Delete',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ),
              ],
            ),
    ),
  );

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'vaccination':
        return Icons.vaccines;
      case 'treatment':
        return Icons.local_hospital;
      case 'deworming':
        return Icons.health_and_safety;
      case 'mortality':
        return Icons.highlight_off;
      default:
        return Icons.info;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'vaccination':
        return AppColors.info;
      case 'treatment':
        return AppColors.warning;
      case 'deworming':
        return AppColors.primaryGreen;
      case 'mortality':
        return AppColors.danger;
      default:
        return AppColors.text;
    }
  }
}
