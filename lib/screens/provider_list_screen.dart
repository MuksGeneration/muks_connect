import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_theme.dart';
import '../services/data_service.dart';

class ProviderListScreen extends StatefulWidget {
  const ProviderListScreen({super.key});

  @override
  State<ProviderListScreen> createState() => _ProviderListScreenState();
}

class _ProviderListScreenState extends State<ProviderListScreen> {
  String _searchQuery = '';
  bool _onlyVerified = false;
  double _minRating = 0.0;
  String _selectedSkill = 'All';
  double _maxDistance = 50.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DataService>().fetchRealData();
    });
  }

  final List<String> _skillsList = [
    'All',
    'Wiring & Rewiring',
    'Fault Finding & Repair',
    'Electrical Installation',
    'Solar System Setup',
    'Industrial Installation',
  ];

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Advanced Filters',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _onlyVerified = false;
                            _minRating = 0.0;
                            _selectedSkill = 'All';
                            _maxDistance = 50.0;
                          });
                          setState(() {});
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const Divider(),
                  
                  // Switch for ERA Verification Status
                  SwitchListTile(
                    title: const Text('ERA Certified Only', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Only show verified electricians with active permits', style: TextStyle(fontSize: 11)),
                    value: _onlyVerified,
                    activeColor: AppColors.primary,
                    onChanged: (bool val) {
                      setModalState(() {
                        _onlyVerified = val;
                      });
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 10),

                  // Ratings selector
                  const Text('Minimum Rating', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [0.0, 4.0, 4.5, 4.8].map((rating) {
                      final label = rating == 0.0 ? 'Any' : '$rating★';
                      final selected = _minRating == rating;
                      return ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        selectedColor: AppColors.primaryFixed,
                        onSelected: (val) {
                          setModalState(() {
                            _minRating = rating;
                          });
                          setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Skill Category Selector
                  const Text('Technical Skills', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedSkill,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    items: _skillsList.map((skill) {
                      return DropdownMenuItem(value: skill, child: Text(skill, style: const TextStyle(fontSize: 13)));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() {
                          _selectedSkill = val;
                        });
                        setState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // Proximity slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Proximity (Distance)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('${_maxDistance.round()} km', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                    ],
                  ),
                  Slider(
                    value: _maxDistance,
                    min: 5.0,
                    max: 50.0,
                    divisions: 9,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setModalState(() {
                        _maxDistance = val;
                      });
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Apply Filters', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get title from arguments, fallback to "Electricians"
    final category = (ModalRoute.of(context)?.settings.arguments as String?) ?? 'Electricians';

    final dataService = context.watch<DataService>();
    
    // Filter providers based on search query + advanced parameters
    final filteredProviders = dataService.providers.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                            p.location.toLowerCase().contains(_searchQuery.toLowerCase());
      
      // Filter by category specialty mapping
      bool matchesCategory = true;
      if (category == 'Electricians') {
        matchesCategory = p.specialty.contains('Electrician');
      } else if (category == 'Technicians') {
        matchesCategory = p.specialty.contains('Technician');
      } else if (category == 'Engineers') {
        matchesCategory = p.specialty.contains('Engineer');
      }

      // Filter by verification status (Kato and Sarah are verified in mock DB)
      bool matchesVerified = !_onlyVerified || (p.id == 'joseph-kato' || p.id == 'Zart-Electrical');

      // Filter by rating
      bool matchesRating = p.rating >= _minRating;

      // Filter by skill
      bool matchesSkill = _selectedSkill == 'All' || p.services.contains(_selectedSkill);

      return matchesSearch && matchesCategory && matchesVerified && matchesRating && matchesSkill;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
        ),
        title: Text(
          category,
          style: AppTextStyles.titleLarge.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _showFilterSheet,
            icon: const Icon(Icons.tune_rounded, color: Colors.white, size: 24),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(AppSpacing.containerPadding),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.3),
                  width: 1.0,
                ),
              ),
              child: TextField(
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search ${category.toLowerCase()}...',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),

          // Provider List
          Expanded(
            child: filteredProviders.isEmpty
                ? Center(
                    child: Text(
                      'No professionals found',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.containerPadding),
                    itemCount: filteredProviders.length,
                    itemBuilder: (context, index) {
                      final provider = filteredProviders[index];
                      return _buildProviderCard(context, provider);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderCard(BuildContext context, ElectricalProvider provider) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: AppColors.outlineVariant.withValues(alpha: 0.3),
          width: 1.0,
        ),
      ),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/technician-profile',
            arguments: provider.id,
          );
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryFixed,
                backgroundImage: AssetImage(provider.avatarAsset),
              ),
              const SizedBox(width: 16),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          provider.name,
                          style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                        ),
                        if (provider.id == 'joseph-kato' || provider.id == 'Zart-Electrical') ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded, color: AppColors.primary, size: 16),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      provider.specialty,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          provider.location,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Rating & Chevron
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, color: Color(0xFFFABD00), size: 16),
                  const SizedBox(width: 4),
                  Text(
                    provider.rating.toString(),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '(${provider.reviewsCount})',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    size: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
