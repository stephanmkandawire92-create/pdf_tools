import 'package:flutter/material.dart';

import '../../domain/models/pdf_operation.dart';

class ToolExecutionScreen extends StatelessWidget {
  const ToolExecutionScreen({super.key, required this.feature});

  final PdfFeature feature;

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (feature.capability.status) {
      PlatformCapabilityStatus.implemented => Colors.green,
      PlatformCapabilityStatus.implementedWithLimitations => Colors.orange,
      PlatformCapabilityStatus.requiresLocalComponent => Colors.blue,
      PlatformCapabilityStatus.notImplemented => Colors.grey,
    };

    return Scaffold(
      appBar: AppBar(title: Text(feature.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _statusName(feature.capability.status),
                style: TextStyle(
                  color: badgeColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              feature.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            if (feature.subtitle != null) ...[
              Text('Subtitle: ${feature.subtitle!}'),
              const SizedBox(height: 8),
            ],
            Text('Input: ${feature.inputFormats.join(', ')}'),
            const SizedBox(height: 4),
            Text('Output: ${feature.outputFormats.join(', ')}'),
            const SizedBox(height: 12),
            Text(
              feature.capability.note,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Running ${feature.title}...')),
                  );
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Run Tool'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusName(PlatformCapabilityStatus status) {
    switch (status) {
      case PlatformCapabilityStatus.implemented:
        return 'Fully implemented';
      case PlatformCapabilityStatus.implementedWithLimitations:
        return 'Implemented with limitations';
      case PlatformCapabilityStatus.requiresLocalComponent:
        return 'Requires local component';
      case PlatformCapabilityStatus.notImplemented:
        return 'Not implemented';
    }
  }
}
