import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/revenue_service.dart';
import '../blocs/service/service_cubit.dart';
import '../blocs/service/service_state.dart';

/// Searchable dropdown for selecting a revenue service
class ServiceDropdown extends StatefulWidget {
  final RevenueService? selectedService;
  final ValueChanged<RevenueService> onServiceSelected;
  final String? hint;
  final bool enabled;

  const ServiceDropdown({
    Key? key,
    this.selectedService,
    required this.onServiceSelected,
    this.hint,
    this.enabled = true,
  }) : super(key: key);

  @override
  State<ServiceDropdown> createState() => _ServiceDropdownState();
}

class _ServiceDropdownState extends State<ServiceDropdown> {
  @override
  void initState() {
    super.initState();
    // Load services when widget is created
    context.read<ServiceCubit>().loadServices();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiceCubit, ServiceState>(
      builder: (context, state) {
        if (state is ServiceLoading) {
          return _buildLoadingDropdown();
        }

        if (state is ServiceError) {
          return _buildErrorDropdown(state.message);
        }

        if (state is ServicesLoaded) {
          return _buildServicesDropdown(state.services);
        }

        return _buildEmptyDropdown();
      },
    );
  }

  Widget _buildLoadingDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text(
            'Loading services...',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorDropdown(String error) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.red),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Text(error, style: const TextStyle(color: Colors.red)),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<ServiceCubit>().loadServices();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'No services available',
        style: TextStyle(color: Colors.grey[600]),
      ),
    );
  }

  Widget _buildServicesDropdown(List<RevenueService> services) {
    if (services.isEmpty) {
      return _buildEmptyDropdown();
    }

    return InkWell(
      onTap: widget.enabled ? () => _showServicePicker(services) : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(
            color: widget.enabled ? Colors.grey : Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: widget.selectedService != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.selectedService!.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.selectedService!.formattedAmount,
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      widget.hint ?? 'Select a service',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color: widget.enabled ? Colors.grey[700] : Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }

  void _showServicePicker(List<RevenueService> services) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ServicePickerSheet(
        services: services,
        selectedService: widget.selectedService,
        onServiceSelected: (service) {
          widget.onServiceSelected(service);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

class _ServicePickerSheet extends StatefulWidget {
  final List<RevenueService> services;
  final RevenueService? selectedService;
  final ValueChanged<RevenueService> onServiceSelected;

  const _ServicePickerSheet({
    required this.services,
    this.selectedService,
    required this.onServiceSelected,
  });

  @override
  State<_ServicePickerSheet> createState() => _ServicePickerSheetState();
}

class _ServicePickerSheetState extends State<_ServicePickerSheet> {
  late List<RevenueService> filteredServices;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    filteredServices = widget.services;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterServices(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredServices = widget.services;
      } else {
        filteredServices = widget.services
            .where(
              (service) =>
                  service.name.toLowerCase().contains(query.toLowerCase()) ||
                  service.serviceType.toLowerCase().contains(
                    query.toLowerCase(),
                  ),
            )
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Service',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            // Search field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search services...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _filterServices('');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: _filterServices,
              ),
            ),
            const SizedBox(height: 16),
            // Services list
            Expanded(
              child: filteredServices.isEmpty
                  ? Center(
                      child: Text(
                        'No services found',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: filteredServices.length,
                      itemBuilder: (context, index) {
                        final service = filteredServices[index];
                        final isSelected =
                            widget.selectedService?.id == service.id;

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isSelected
                                ? Theme.of(context).primaryColor
                                : Colors.grey[300],
                            child: Icon(
                              _getServiceIcon(service.serviceType),
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey[700],
                            ),
                          ),
                          title: Text(
                            service.name,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          subtitle: Text(service.serviceType),
                          trailing: Text(
                            service.formattedAmount,
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          selected: isSelected,
                          onTap: () => widget.onServiceSelected(service),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  IconData _getServiceIcon(String serviceType) {
    switch (serviceType.toLowerCase()) {
      case 'parking':
        return Icons.local_parking;
      case 'market':
        return Icons.store;
      case 'business_permit':
        return Icons.business;
      case 'land_rates':
        return Icons.landscape;
      default:
        return Icons.receipt;
    }
  }
}

// Made with Bob
