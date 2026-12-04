import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../herd/domain/entities/animal.dart';
import '../../../herd/presentation/pages/pig_profile_details_page.dart';
import '../../../herd/presentation/providers/herd_provider.dart';
import '../../domain/entities/pregnancy.dart';
import '../providers/pregnancy_provider.dart';

class PregnancyPage extends ConsumerStatefulWidget {
  const PregnancyPage({super.key});

  @override
  ConsumerState<PregnancyPage> createState() => _PregnancyPageState();
}

class _PregnancyPageState extends ConsumerState<PregnancyPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pregnancies = ref.watch(pregnancyProvider);
    final herd = ref.watch(herdProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pregnancy tracking'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pig status'),
            Tab(text: 'Pregnancy records'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPregnancy(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Record insemination'),
      ),
      body: pregnancies.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorState(
          message: '$error',
          onRetry: () => ref.invalidate(pregnancyProvider),
        ),
        data: (items) {
          return TabBarView(
            controller: _tabController,
            children: [
              herd.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorState(
                  message: 'Could not load pigs: $error',
                  onRetry: () => ref.invalidate(herdProvider),
                ),
                data: (animals) => _PigStatusBrowser(
                  items: items,
                  animals: animals,
                  onRefresh: () async {
                    await Future.wait([
                      ref.refresh(pregnancyProvider.future),
                      ref.refresh(herdProvider.future),
                    ]);
                  },
                ),
              ),
              RefreshIndicator(
                onRefresh: () async => ref.refresh(pregnancyProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: items.isEmpty
                      ? const [
                          Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'No pregnancy records yet. Add an insemination record to begin.',
                              ),
                            ),
                          ),
                        ]
                      : [
                          _Summary(items: items),
                          const SizedBox(height: 16),
                          _PregnancyGrid(items: items),
                        ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddPregnancy(BuildContext context, WidgetRef ref) async {
    late final List<Animal> animals;
    try {
      animals = await ref.read(herdProvider.future);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load the herd: $error')),
        );
      }
      return;
    }
    if (!context.mounted) return;
    final femalePigs = animals
        .where(
          (animal) =>
              animal.sex.trim().toLowerCase() == 'female' &&
              animal.status == 'active',
        )
        .toList();
    if (femalePigs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add an active female pig in Herd before recording insemination.',
          ),
        ),
      );
      return;
    }
    var sowId = femalePigs.first.id;
    var matingDate = DateTime.now();
    var status = 'suspected';
    final semenController = TextEditingController();
    final litterController = TextEditingController();
    final notesController = TextEditingController();
    try {
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Record insemination',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: sowId,
                    decoration: const InputDecoration(
                      labelText: 'Female pig (Pig ID)',
                    ),
                    items: femalePigs
                        .map(
                          (pig) => DropdownMenuItem(
                            value: pig.id,
                            child: Text('${pig.tag} · Pig ID ${pig.id}'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setSheetState(() => sowId = value ?? sowId),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Insemination date'),
                    subtitle: Text(_date(matingDate)),
                    trailing: const Icon(Icons.calendar_month_outlined),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDate: matingDate,
                      );
                      if (picked != null) {
                        setSheetState(() => matingDate = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: semenController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Semen used',
                      hintText: 'e.g. Large White, batch LW-24',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                        value: 'suspected',
                        child: Text('Suspected'),
                      ),
                      DropdownMenuItem(
                        value: 'confirmed',
                        child: Text('Confirmed'),
                      ),
                      DropdownMenuItem(
                        value: 'high_risk',
                        child: Text('High risk'),
                      ),
                    ],
                    onChanged: (value) =>
                        setSheetState(() => status = value ?? status),
                  ),
                  TextField(
                    controller: litterController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Expected litter size',
                    ),
                  ),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    child: Text(
                      'Save (due ${_date(matingDate.add(const Duration(days: 114)))})',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (result != true || !context.mounted) return;
      await ref
          .read(pregnancyProvider.notifier)
          .create(
            sowId: sowId,
            matingDate: matingDate,
            semenUsed: semenController.text,
            status: status,
            expectedLitterSize: int.tryParse(litterController.text),
            notes: notesController.text,
          );
    } finally {
      semenController.dispose();
      litterController.dispose();
      notesController.dispose();
    }
  }
}

enum _PigStatusView { pregnant, inseminated, both }

class _PigStatusBrowser extends StatefulWidget {
  const _PigStatusBrowser({
    required this.items,
    required this.animals,
    required this.onRefresh,
  });

  final List<Pregnancy> items;
  final List<Animal> animals;
  final Future<void> Function() onRefresh;

  @override
  State<_PigStatusBrowser> createState() => _PigStatusBrowserState();
}

class _PigStatusBrowserState extends State<_PigStatusBrowser> {
  late final PageController _pageController;
  _PigStatusView _selectedView = _PigStatusView.pregnant;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activePregnancies = widget.items
        .where((item) => item.status != 'farrowed' && item.status != 'aborted')
        .toList();
    final inseminatedIds = activePregnancies.map((item) => item.sowId).toSet();
    final pregnantIds = widget.animals
        .where((animal) => animal.isPregnant)
        .map((animal) => animal.id)
        .toSet();
    final counts = <_PigStatusView, int>{
      _PigStatusView.pregnant: pregnantIds.length,
      _PigStatusView.inseminated: inseminatedIds
          .intersection(widget.animals.map((animal) => animal.id).toSet())
          .length,
      _PigStatusView.both: pregnantIds.intersection(inseminatedIds).length,
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: SegmentedButton<_PigStatusView>(
            segments: [
              for (final view in _PigStatusView.values)
                ButtonSegment(
                  value: view,
                  label: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _viewLabel(view),
                        key: ValueKey('pig-status-label-${view.name}'),
                      ),
                      Text(
                        '${counts[view]}',
                        key: ValueKey('pig-status-count-${view.name}'),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  tooltip: '${counts[view]} pigs',
                ),
            ],
            selected: {_selectedView},
            showSelectedIcon: false,
            onSelectionChanged: (selection) {
              final view = selection.first;
              setState(() => _selectedView = view);
              _pageController.animateToPage(
                view.index,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
              );
            },
          ),
        ),
        Expanded(
          child: PageView(
            key: const ValueKey('insemination-pig-status-pages'),
            controller: _pageController,
            onPageChanged: (index) =>
                setState(() => _selectedView = _PigStatusView.values[index]),
            children: [
              for (final view in _PigStatusView.values)
                RefreshIndicator(
                  onRefresh: widget.onRefresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    children: [
                      Text(_viewDescription(view)),
                      const SizedBox(height: 12),
                      _InseminatedPigGrid(
                        items: activePregnancies,
                        animals: widget.animals,
                        filter: view,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

String _viewLabel(_PigStatusView view) => switch (view) {
  _PigStatusView.pregnant => 'Pregnant',
  _PigStatusView.inseminated => 'Inseminated',
  _PigStatusView.both => 'Both',
};

String _viewDescription(_PigStatusView view) => switch (view) {
  _PigStatusView.pregnant => 'Pigs marked pregnant in Herd',
  _PigStatusView.inseminated => 'Pigs with an active insemination record',
  _PigStatusView.both => 'Pigs marked pregnant with an active insemination',
};

class _Summary extends StatelessWidget {
  const _Summary({required this.items});
  final List<Pregnancy> items;

  @override
  Widget build(BuildContext context) {
    final active = items
        .where((item) => item.status != 'farrowed' && item.status != 'aborted')
        .length;
    final dueSoon = items.where((item) => item.isDueSoon).length;
    final overdue = items.where((item) => item.isOverdue).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Metric(label: 'Active', value: '$active'),
            _Metric(
              label: 'Due soon',
              value: '$dueSoon',
              color: AppColors.warmGold,
            ),
            _Metric(
              label: 'Overdue',
              value: '$overdue',
              color: AppColors.danger,
            ),
          ],
        ),
      ),
    );
  }
}

class _InseminatedPigGrid extends StatelessWidget {
  const _InseminatedPigGrid({
    required this.items,
    required this.animals,
    required this.filter,
  });

  final List<Pregnancy> items;
  final List<Animal> animals;
  final _PigStatusView filter;

  @override
  Widget build(BuildContext context) {
    final inseminatedIds = items.map((item) => item.sowId).toSet();
    final matchingAnimals = animals.where((animal) {
      final isInseminated = inseminatedIds.contains(animal.id);
      return switch (filter) {
        _PigStatusView.pregnant => animal.isPregnant,
        _PigStatusView.inseminated => isInseminated,
        _PigStatusView.both => animal.isPregnant && isInseminated,
      };
    }).toList();
    if (matchingAnimals.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: Text('No pigs match this view yet.')),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: matchingAnimals.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 210,
      ),
      itemBuilder: (context, index) {
        final animal = matchingAnimals[index];
        final pregnancy = items
            .where((item) => item.sowId == animal.id)
            .firstOrNull;
        return _InseminatedPigCard(
          pregnancy: pregnancy,
          animal: animal,
          onTap: () => _showInseminatedPigDetails(context, animal, pregnancy),
        );
      },
    );
  }
}

void _showInseminatedPigDetails(
  BuildContext context,
  Animal animal,
  Pregnancy? pregnancy,
) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PigProfileDetailsPage(
        animal: animal,
        sections: pregnancy == null
            ? const []
            : [
                PigProfileSection(
                  title: 'Insemination Details',
                  details: [
                    PigProfileValue(
                      label: 'Status',
                      value: _statusLabel(pregnancy.status),
                    ),
                    PigProfileValue(
                      label: 'Days pregnant',
                      value: '${pregnancy.daysPregnant}',
                    ),
                    PigProfileValue(
                      label: 'Insemination date',
                      value: _date(pregnancy.matingDate),
                    ),
                    PigProfileValue(
                      label: 'Expected farrowing',
                      value: _date(pregnancy.expectedFarrowingDate),
                    ),
                    if (pregnancy.semenUsed?.trim().isNotEmpty == true)
                      PigProfileValue(
                        label: 'Semen used',
                        value: pregnancy.semenUsed!,
                      ),
                    if (pregnancy.expectedLitterSize != null)
                      PigProfileValue(
                        label: 'Expected litter',
                        value: '${pregnancy.expectedLitterSize}',
                      ),
                    if (pregnancy.notes?.trim().isNotEmpty == true)
                      PigProfileValue(label: 'Notes', value: pregnancy.notes!),
                  ],
                ),
              ],
      ),
    ),
  );
}

class _InseminatedPigCard extends StatelessWidget {
  const _InseminatedPigCard({
    required this.pregnancy,
    required this.animal,
    required this.onTap,
  });

  final Pregnancy? pregnancy;
  final Animal animal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = pregnancy?.isOverdue == true
        ? AppColors.danger
        : pregnancy?.isDueSoon == true
        ? AppColors.warmGold
        : AppColors.primaryGreen;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: statusColor.withValues(alpha: .14),
                    child: Icon(
                      Icons.favorite_outline,
                      color: statusColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      animal.name?.trim().isNotEmpty == true
                          ? animal.name!
                          : animal.tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Pig ID: ${animal.id}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Text('Type: ${animal.type.isEmpty ? 'Pig' : animal.type}'),
              Text('Sex: ${animal.sex.isEmpty ? 'Unknown' : animal.sex}'),
              if (animal.weightKg != null)
                Text('Weight: ${animal.weightKg} kg'),
              if (pregnancy != null)
                Text('Days pregnant: ${pregnancy!.daysPregnant}')
              else
                const Text('Pregnant'),
              const Spacer(),
              if (pregnancy != null) ...[
                Text(
                  '${_pregnancyCountdownLabel(pregnancy!)} · Due ${_date(pregnancy!.expectedFarrowingDate)}',
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _statusLabel(pregnancy!.status),
                  style: Theme.of(
                    context,
                  ).textTheme.labelMedium?.copyWith(color: statusColor),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PregnancyGrid extends StatelessWidget {
  const _PregnancyGrid({required this.items});
  final List<Pregnancy> items;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: items.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 224,
    ),
    itemBuilder: (context, index) => _PregnancyCard(pregnancy: items[index]),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: Theme.of(
          context,
        ).textTheme.headlineSmall?.copyWith(color: color),
      ),
      Text(label),
    ],
  );
}

class _PregnancyCard extends StatelessWidget {
  const _PregnancyCard({required this.pregnancy});
  final Pregnancy pregnancy;
  @override
  Widget build(BuildContext context) {
    final color = pregnancy.isOverdue
        ? AppColors.danger
        : pregnancy.isDueSoon
        ? AppColors.warmGold
        : AppColors.primaryGreen;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: color.withValues(alpha: .14),
                  child: Icon(Icons.favorite_outline, color: color, size: 20),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pregnancy.sowTag ?? 'Sow ${pregnancy.sowId}',
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _PregnancyDetail(
              label: 'Days pregnant',
              value: '${pregnancy.daysPregnant}',
            ),
            _PregnancyDetail(
              label: 'Time remaining',
              value: _pregnancyCountdownLabel(pregnancy),
            ),
            _PregnancyDetail(
              label: 'Semen used',
              value: pregnancy.semenUsed?.isNotEmpty == true
                  ? pregnancy.semenUsed!
                  : 'Not recorded',
            ),
            const Spacer(),
            Text(
              'Due ${_date(pregnancy.expectedFarrowingDate)} · ${_statusLabel(pregnancy.status)}',
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _PregnancyDetail extends StatelessWidget {
  const _PregnancyDetail({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

String _pregnancyCountdownLabel(Pregnancy pregnancy) {
  if (pregnancy.status == 'farrowed') return 'Farrowed';
  if (pregnancy.status == 'aborted') return 'Aborted';
  final days = pregnancy.daysUntilExpectedFarrowing;
  if (days < 0) return '${-days} days overdue';
  return '$days days until farrowing';
}

String _statusLabel(String value) => value.replaceAll('_', ' ');
