import '../models/event.dart';

class FilterService {
  static const List<String> allOrganizations = [
    'DVG America',
    'AWMA',
    'USCA',
    'United Doberman Club',
    'US Boxer Association',
    'US Rottweiler Club',
    'Working Dutch Shepherd Association',
    'AWDF', // Parent organization
  ];

  static const List<String> breedSpecificOrganizations = [
    'AWMA',
    'USCA',
    'United Doberman Club',
    'US Boxer Association',
    'US Rottweiler Club',
    'Working Dutch Shepherd Association',
  ];

  static Set<String> _selectedOrganizations = Set.from(allOrganizations);

  static Set<String> get selectedOrganizations =>
      Set.from(_selectedOrganizations);

  static bool isOrganizationSelected(String organization) {
    return _selectedOrganizations.contains(organization);
  }

  static void toggleOrganization(String organization) {
    if (_selectedOrganizations.contains(organization)) {
      _selectedOrganizations.remove(organization);

      // If deselecting a breed-specific org, check if AWDF should be deselected
      if (breedSpecificOrganizations.contains(organization)) {
        bool hasAnyBreedOrgSelected = breedSpecificOrganizations.any(
          (org) => _selectedOrganizations.contains(org),
        );
        if (!hasAnyBreedOrgSelected) {
          _selectedOrganizations.remove('AWDF');
        }
      }
    } else {
      _selectedOrganizations.add(organization);

      // If selecting a breed-specific org, auto-select AWDF
      if (breedSpecificOrganizations.contains(organization)) {
        _selectedOrganizations.add('AWDF');
      }
    }
  }

  static void selectAll() {
    _selectedOrganizations = Set.from(allOrganizations);
  }

  static void deselectAll() {
    _selectedOrganizations.clear();
  }

  static List<Event> filterEvents(List<Event> events) {
    return events
        .where((event) => _selectedOrganizations.contains(event.organization))
        .toList();
  }

  static int getSelectedCount() {
    return _selectedOrganizations.length;
  }

  // Get the primary breed for an organization
  static String getOrganizationBreed(String organization) {
    switch (organization) {
      case 'AWMA':
        return 'Belgian Malinois';
      case 'USCA':
        return 'German Shepherd';
      case 'United Doberman Club':
        return 'Doberman';
      case 'US Boxer Association':
        return 'Boxer';
      case 'US Rottweiler Club':
        return 'Rottweiler';
      case 'Working Dutch Shepherd Association':
        return 'Dutch Shepherd';
      case 'DVG America':
        return 'All Breeds';
      case 'AWDF':
        return 'All AWDF Breeds';
      default:
        return 'Unknown';
    }
  }
}
