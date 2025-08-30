import 'package:flutter/material.dart';
import '../services/filter_service.dart';

class OrganizationFilterWidget extends StatefulWidget {
  final VoidCallback? onFilterChanged;
  final bool showAsModal;

  const OrganizationFilterWidget({
    super.key,
    this.onFilterChanged,
    this.showAsModal = false,
  });

  @override
  State<OrganizationFilterWidget> createState() =>
      _OrganizationFilterWidgetState();
}

class _OrganizationFilterWidgetState extends State<OrganizationFilterWidget> {
  @override
  Widget build(BuildContext context) {
    if (widget.showAsModal) {
      return _buildModal();
    } else {
      return _buildInline();
    }
  }

  Widget _buildModal() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filter Organizations',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildFilterContent(),
          const SizedBox(height: 16),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  setState(() {
                    FilterService.deselectAll();
                  });
                  widget.onFilterChanged?.call();
                },
                child: const Text('Clear All'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  setState(() {
                    FilterService.selectAll();
                  });
                  widget.onFilterChanged?.call();
                },
                child: const Text('Select All'),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInline() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.filter_list, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Organization Filter',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                Text(
                  '${FilterService.getSelectedCount()}/${FilterService.allOrganizations.length} selected',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildFilterContent(),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      FilterService.deselectAll();
                    });
                    widget.onFilterChanged?.call();
                  },
                  child: const Text('Clear All'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    setState(() {
                      FilterService.selectAll();
                    });
                    widget.onFilterChanged?.call();
                  },
                  child: const Text('Select All'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterContent() {
    return Column(
      children: [
        // Breed-specific organizations
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Breed-Specific Organizations',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
        const SizedBox(height: 8),
        ...FilterService.breedSpecificOrganizations.map(
          (org) => CheckboxListTile(
            title: Text(org),
            subtitle: Text(FilterService.getOrganizationBreed(org)),
            value: FilterService.isOrganizationSelected(org),
            onChanged: (value) {
              setState(() {
                FilterService.toggleOrganization(org);
              });
              widget.onFilterChanged?.call();
            },
            dense: true,
          ),
        ),

        const SizedBox(height: 16),

        // Multi-breed organizations
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Multi-Breed Organizations',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          title: const Text('DVG America'),
          subtitle: Text(FilterService.getOrganizationBreed('DVG America')),
          value: FilterService.isOrganizationSelected('DVG America'),
          onChanged: (value) {
            setState(() {
              FilterService.toggleOrganization('DVG America');
            });
            widget.onFilterChanged?.call();
          },
          dense: true,
        ),

        const SizedBox(height: 16),

        // Parent organizations
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Championship Organizations',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          title: const Text('AWDF'),
          subtitle: const Text(
            'Auto-selected when any breed-specific org is selected',
          ),
          value: FilterService.isOrganizationSelected('AWDF'),
          onChanged:
              FilterService.breedSpecificOrganizations.any(
                (org) => FilterService.isOrganizationSelected(org),
              )
              ? null // Disable if any breed org is selected
              : (value) {
                  setState(() {
                    FilterService.toggleOrganization('AWDF');
                  });
                  widget.onFilterChanged?.call();
                },
          dense: true,
        ),
      ],
    );
  }
}
