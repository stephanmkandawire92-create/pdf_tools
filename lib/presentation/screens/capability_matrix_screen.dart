import 'package:flutter/material.dart';
import '../../domain/models/feature_registry.dart';
import '../../domain/models/pdf_operation.dart';

class CapabilityMatrixScreen extends StatelessWidget {
  const CapabilityMatrixScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Platform Capability Matrix'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: FeatureRegistry.features.length,
        itemBuilder: (context, index) {
          final feature = FeatureRegistry.features[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${index + 1}. ${feature.title}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(feature.capability.status).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _getStatusText(feature.capability.status),
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _getStatusColor(feature.capability.status)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(feature.description, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                  const SizedBox(height: 10),
                  Row(
                    children: const [
                      _PlatformBadge(name: 'Android', supported: true),
                      _PlatformBadge(name: 'iOS', supported: true),
                      _PlatformBadge(name: 'Windows', supported: true),
                      _PlatformBadge(name: 'macOS', supported: true),
                      _PlatformBadge(name: 'Linux', supported: true),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Note: ${feature.capability.note}', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade600)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Color _getStatusColor(PlatformCapabilityStatus status) {
    switch (status) {
      case PlatformCapabilityStatus.implemented:
        return Colors.green;
      case PlatformCapabilityStatus.implementedWithLimitations:
        return Colors.amber.shade800;
      case PlatformCapabilityStatus.requiresLocalComponent:
        return Colors.blue;
      case PlatformCapabilityStatus.notImplemented:
        return Colors.grey;
    }
  }

  String _getStatusText(PlatformCapabilityStatus status) {
    switch (status) {
      case PlatformCapabilityStatus.implemented:
        return 'Fully Implemented';
      case PlatformCapabilityStatus.implementedWithLimitations:
        return 'With Limitations';
      case PlatformCapabilityStatus.requiresLocalComponent:
        return 'Requires Local Component';
      case PlatformCapabilityStatus.notImplemented:
        return 'Not Implemented';
    }
  }
}

class _PlatformBadge extends StatelessWidget {
  final String name;
  final bool supported;

  const _PlatformBadge({required this.name, required this.supported});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: supported ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: supported ? Colors.green.shade300 : Colors.red.shade300, width: 0.5),
      ),
      child: Text(
        name,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: supported ? Colors.green.shade800 : Colors.red.shade800),
      ),
    );
  }
}
