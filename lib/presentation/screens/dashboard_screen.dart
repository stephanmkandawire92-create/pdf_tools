import 'package:flutter/material.dart';
import '../../domain/models/pdf_operation.dart';
import '../../domain/models/feature_registry.dart';
import '../../services/file_manager_service.dart';
import '../widgets/app_tool_icon.dart';
import 'tool_execution_screen.dart';
import 'pdf_viewer_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _selectedSection = 'All Tools';
  String _searchQuery = '';
  List<RecentFileItem> _recentFiles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final recents = await FileManagerService.getRecentFiles();
    setState(() {
      _recentFiles = recents.isNotEmpty
          ? recents
          : [
              RecentFileItem(
                path: 'Project Proposal.pdf',
                name: 'Project Proposal.pdf',
                timestamp: DateTime.now(),
                size: 3565158,
              ),
              RecentFileItem(
                path: 'Q4 Report.pdf',
                name: 'Q4 Report.pdf',
                timestamp: DateTime.now().subtract(const Duration(hours: 18)),
                size: 1258291,
              ),
              RecentFileItem(
                path: 'Client Contract.pdf',
                name: 'Client Contract.pdf',
                timestamp: DateTime.now().subtract(const Duration(days: 1)),
                size: 573440,
              ),
              RecentFileItem(
                path: 'Analysis.pdf',
                name: 'Analysis.pdf',
                timestamp: DateTime.now().subtract(const Duration(days: 2)),
                size: 2202009,
              ),
            ];
      _isLoading = false;
    });
  }

  IconData _getIconForFeature(IconDataKey key) {
    switch (key) {
      case IconDataKey.compress: return Icons.compress;
      case IconDataKey.convert: return Icons.transform;
      case IconDataKey.ocr: return Icons.document_scanner;
      case IconDataKey.powerpoint: return Icons.slideshow;
      case IconDataKey.image: return Icons.image;
      case IconDataKey.excel: return Icons.table_chart;
      case IconDataKey.word: return Icons.description;
      case IconDataKey.pdfa: return Icons.picture_as_pdf;
      case IconDataKey.text: return Icons.text_snippet;
      case IconDataKey.rtf: return Icons.text_format;
      case IconDataKey.odt: return Icons.article;
      case IconDataKey.odp: return Icons.analytics;
      case IconDataKey.ods: return Icons.border_all;
      case IconDataKey.hwp: return Icons.font_download;
      case IconDataKey.html: return Icons.code;
      case IconDataKey.epub: return Icons.menu_book;
      case IconDataKey.csv: return Icons.view_week;
      case IconDataKey.edit: return Icons.edit_note;
      case IconDataKey.annotate: return Icons.rate_review;
      case IconDataKey.form: return Icons.input;
      case IconDataKey.read: return Icons.chrome_reader_mode;
      case IconDataKey.scan: return Icons.document_scanner;
      case IconDataKey.crop: return Icons.crop;
      case IconDataKey.redact: return Icons.cleaning_services;
      case IconDataKey.watermark: return Icons.branding_watermark;
      case IconDataKey.numberPages: return Icons.format_list_numbered;
      case IconDataKey.deletePages: return Icons.delete_sweep;
      case IconDataKey.extractPages: return Icons.file_open;
      case IconDataKey.rotate: return Icons.rotate_right;
      case IconDataKey.merge: return Icons.call_merge;
      case IconDataKey.organize: return Icons.grid_view;
      case IconDataKey.split: return Icons.call_split;
      case IconDataKey.sign: return Icons.draw;
      case IconDataKey.unlock: return Icons.lock_open;
      case IconDataKey.protect: return Icons.lock;
      case IconDataKey.flatten: return Icons.layers_clear;
      case IconDataKey.zip: return Icons.folder_zip;
    }
  }

  void _openFeature(PdfFeature feature) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ToolExecutionScreen(feature: feature)),
    ).then((_) => _loadUserData());
  }

  void _handleSidebarTap(String title, {String? featureId}) {
    if (featureId != null) {
      final feat = FeatureRegistry.getFeature(featureId);
      if (feat != null) {
        _openFeature(feat);
        return;
      }
    }
    try {
      final feat = FeatureRegistry.features.firstWhere((f) => f.title.toLowerCase() == title.toLowerCase());
      _openFeature(feat);
      return;
    } catch (_) {}

    setState(() {
      _selectedSection = title;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 700;

    return Scaffold(
      body: Row(
        children: [
          if (isDesktop) _buildSidebar(),
          Expanded(
            child: Container(
              color: const Color(0xFFF4F5F7), // Clean light gray SaaS background
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderBar(isDesktop),
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildWelcomeBanner(),
                                const SizedBox(height: 20),
                                ..._buildToolGridSections(),
                                const SizedBox(height: 36),
                                _buildRecentFilesSection(),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      drawer: isDesktop ? null : Drawer(child: _buildSidebar()),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 250,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                const AppToolIcon(featureId: 'pdf', defaultIcon: Icons.picture_as_pdf, size: 36),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PDF Studio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111827)), overflow: TextOverflow.ellipsis),
                      Text('100% Offline Toolkit', style: TextStyle(fontSize: 10, color: Color(0xFF6B7280)), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFFE5E7EB), height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _buildNavItem('All Tools', Icons.dashboard),
                const _SidebarSectionHeader(title: 'Organize'),
                _buildNavItem('Merge PDF', Icons.call_merge, featureId: 'merge_pdf'),
                _buildNavItem('Split PDF', Icons.call_split, featureId: 'split_pdf'),
                _buildNavItem('Rotate PDF', Icons.rotate_right, featureId: 'rotate_pdf'),
                _buildNavItem('Delete Pages', Icons.delete_sweep, featureId: 'delete_pdf_pages'),
                _buildNavItem('Extract Pages', Icons.file_open, featureId: 'extract_pdf_pages'),
                _buildNavItem('Organize PDF', Icons.grid_view, featureId: 'organize_pdf'),

                const _SidebarSectionHeader(title: 'Convert to PDF'),
                _buildNavItem('Word to PDF', Icons.article, featureId: 'word_to_pdf'),
                _buildNavItem('Excel to PDF', Icons.grid_on, featureId: 'excel_to_pdf'),
                _buildNavItem('PPT to PDF', Icons.co_present, featureId: 'powerpoint_to_pdf'),
                _buildNavItem('JPG to PDF', Icons.photo_library, featureId: 'jpg_to_pdf'),
                _buildNavItem('HTML to PDF', Icons.code, featureId: 'html_to_pdf'),
                _buildNavItem('TXT to PDF', Icons.text_snippet, featureId: 'txt_to_pdf'),

                const _SidebarSectionHeader(title: 'Convert from PDF'),
                _buildNavItem('PDF to Word', Icons.description, featureId: 'pdf_to_word'),
                _buildNavItem('PDF to Excel', Icons.table_chart, featureId: 'pdf_to_excel'),
                _buildNavItem('PDF to PPT', Icons.slideshow, featureId: 'pdf_to_powerpoint'),
                _buildNavItem('PDF to JPG', Icons.collections, featureId: 'pdf_to_jpg'),
                _buildNavItem('PDF to PNG', Icons.collections_bookmark, featureId: 'pdf_to_png'),
                _buildNavItem('PDF to PDF/A', Icons.picture_as_pdf, featureId: 'pdf_to_pdfa'),

                const _SidebarSectionHeader(title: 'Edit & Security'),
                _buildNavItem('Edit PDF', Icons.edit_note, featureId: 'edit_pdf'),
                _buildNavItem('PDF Form Filler', Icons.input, featureId: 'pdf_form_filler'),
                _buildNavItem('Sign PDF', Icons.draw, featureId: 'sign_pdf'),
                _buildNavItem('Protect PDF', Icons.lock, featureId: 'protect_pdf'),
                _buildNavItem('Unlock PDF', Icons.lock_open, featureId: 'unlock_pdf'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text('v1.0.0 (Offline)', style: TextStyle(color: Color(0xFF6B7280), fontSize: 11), overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(String title, IconData icon, {String? featureId}) {
    final isSelected = _selectedSection == title;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        horizontalTitleGap: 12,
        leading: AppToolIcon(
          featureId: featureId ?? title.toLowerCase().replaceAll(' ', '_'),
          defaultIcon: icon,
          size: 26,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? const Color(0xFFE53935) : const Color(0xFF374151),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
        tileColor: isSelected ? const Color(0xFFF3F4F6) : Colors.transparent,
        onTap: () => _handleSidebarTap(title, featureId: featureId),
      ),
    );
  }

  Widget _buildHeaderBar(bool isDesktop) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      color: Colors.white,
      child: Row(
        children: [
          if (!isDesktop)
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu, color: Color(0xFF111827)),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Expanded(
            child: Text(
              _selectedSection == 'All Tools' ? 'Welcome to PDF Studio' : _selectedSection,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                style: const TextStyle(color: Color(0xFF111827), fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search 43+ tools (e.g. merge, OCR, sign)...',
                  hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Streamline your offline PDF workflow with professional Smallpdf-grade tools.',
          style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
        ),
      ],
    );
  }

  List<Widget> _buildToolGridSections() {
    final filteredFeatures = FeatureRegistry.features.where((f) {
      final matchesSearch = _searchQuery.isEmpty ||
          f.title.toLowerCase().contains(_searchQuery) ||
          f.description.toLowerCase().contains(_searchQuery);

      if (!matchesSearch) return false;

      if (_selectedSection == 'All Tools') return true;
      if (_selectedSection.toLowerCase() == f.title.toLowerCase()) return true;

      if (_selectedSection == 'Organize' && f.category == PdfOperationCategory.organization) return true;
      if (_selectedSection == 'Convert to PDF' && f.outputFormats.contains('PDF')) return true;
      if (_selectedSection == 'Convert from PDF' && f.inputFormats.contains('PDF') && !f.outputFormats.contains('PDF')) return true;
      if (_selectedSection == 'Edit & Security' && (f.category == PdfOperationCategory.editing || f.category == PdfOperationCategory.security)) return true;

      return false;
    }).toList();

    if (filteredFeatures.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: Text('No tools match your search criteria.', style: TextStyle(color: Color(0xFF6B7280)))),
        ),
      ];
    }

    return [
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 2.1,
        ),
        itemCount: filteredFeatures.length,
        itemBuilder: (context, index) {
          final feature = filteredFeatures[index];
          return _buildToolCard(feature);
        },
      ),
    ];
  }

  Widget _buildToolCard(PdfFeature feature) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openFeature(feature),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                AppToolIcon(
                  featureId: feature.id,
                  badgeText: feature.badgeText,
                  defaultIcon: _getIconForFeature(feature.iconKey),
                  size: 40,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feature.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          color: Color(0xFF1F2937),
                          letterSpacing: -0.1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        feature.subtitle ?? feature.description,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF6B7280),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentFilesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Recent Files', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111827)), overflow: TextOverflow.ellipsis),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentFiles.length,
              separatorBuilder: (_, _) => const Divider(color: Color(0xFFE5E7EB), height: 1),
              itemBuilder: (context, index) {
                final file = _recentFiles[index];
                return ListTile(
                  dense: true,
                  leading: const AppToolIcon(featureId: 'pdf', defaultIcon: Icons.picture_as_pdf, size: 28),
                  title: Text(file.name, style: const TextStyle(color: Color(0xFF1F2937), fontWeight: FontWeight.w500, fontSize: 13)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${(file.size / (1024 * 1024)).toStringAsFixed(1)} MB', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
                      const SizedBox(width: 24),
                      Text(
                        index == 0 ? 'Today, 11:45 AM' : index == 1 ? 'Yesterday, 4:20 PM' : index == 2 ? 'Yesterday, 9:12 AM' : '2 days ago',
                        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => PdfViewerScreen(filePath: file.path)));
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _SidebarSectionHeader extends StatelessWidget {
  final String title;

  const _SidebarSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(color: Color(0xFF6B7280), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
      ),
    );
  }
}
