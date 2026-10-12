import 'package:flutter/material.dart';
import '../../domain/models/pdf_operation.dart';
import '../../domain/models/feature_registry.dart';
import '../../services/file_manager_service.dart';
import '../widgets/app_tool_icon.dart';
import 'tool_execution_screen.dart';
import 'capability_matrix_screen.dart';
import 'pdf_viewer_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String selectedSection = 'All Tools';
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
              RecentFileItem(path: 'Project Proposal.pdf', name: 'Project Proposal.pdf', timestamp: DateTime.now(), size: 3565158),
              RecentFileItem(path: 'Q4 Report.pdf', name: 'Q4 Report.pdf', timestamp: DateTime.now().subtract(const Duration(hours: 18)), size: 1258291),
              RecentFileItem(path: 'Client Contract.pdf', name: 'Client Contract.pdf', timestamp: DateTime.now().subtract(const Duration(days: 1)), size: 573440),
              RecentFileItem(path: 'Analysis.pdf', name: 'Analysis.pdf', timestamp: DateTime.now().subtract(const Duration(days: 2)), size: 2202009),
            ];
      _isLoading = false;
    });
  }

  void _openFeature(PdfFeature feature) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ToolExecutionScreen(feature: feature)),
    ).then((_) => _loadUserData());
  }

  void _handleNavigationTap(String title, {String? featureId}) {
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
      selectedSection = title;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      body: Row(
        children: [
          // Left Sidebar Navigation
          if (isDesktop) _buildSidebar(),

          // Main Content Area
          Expanded(
            child: Container(
              color: const Color(0xFF1E1E1E),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Search / Header Area
                  _buildHeaderBar(isDesktop),

                  // Main Scrollable Area (Tools Grid & Recent Files)
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : SingleChildScrollView(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildWelcomeBanner(),
                                const SizedBox(height: 24),
                                ..._buildToolSections(),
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
      color: const Color(0xFF181818),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(20.0),
            child: Row(
              children: [
                Icon(Icons.picture_as_pdf, color: Color(0xFFE53935), size: 30),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PDF Tools',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text('100% Offline Toolkit', style: TextStyle(fontSize: 10, color: Colors.white54)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),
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

                const _SidebarSectionHeader(title: 'Edit & Protect'),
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
                  child: Text('v1.0.0 (Testing)', style: TextStyle(color: Colors.white38, fontSize: 12), overflow: TextOverflow.ellipsis),
                ),
                IconButton(
                  icon: const Icon(Icons.grid_view, color: Colors.white54, size: 18),
                  tooltip: 'Capability Matrix',
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const CapabilityMatrixScreen()));
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(String title, IconData icon, {String? featureId}) {
    final isSelected = selectedSection == title;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        horizontalTitleGap: 12,
        leading: Icon(icon, color: isSelected ? const Color(0xFFE53935) : Colors.white60, size: 19),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
        tileColor: isSelected ? Colors.white.withValues(alpha: 0.06) : Colors.transparent,
        onTap: () => _handleNavigationTap(title, featureId: featureId),
      ),
    );
  }

  Widget _buildHeaderBar(bool isDesktop) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      color: const Color(0xFF1E1E1E),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (!isDesktop)
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Expanded(
            child: Text(
              selectedSection == 'All Tools' ? 'Welcome to PDF Tools' : selectedSection,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 300,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search for a tool (e.g. Merge...)',
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
                filled: true,
                fillColor: const Color(0xFF2A2A2A),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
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
          'Streamline your PDF workflow with powerful tools.',
          style: TextStyle(fontSize: 14, color: Colors.white60),
        ),
      ],
    );
  }

  List<Widget> _buildToolSections() {
    final Map<String, List<PdfFeature>> categories = {
      'Organize': FeatureRegistry.getFeaturesByCategory(PdfOperationCategory.organization),
      'Convert': FeatureRegistry.getFeaturesByCategory(PdfOperationCategory.conversion),
      'Edit & Reader': FeatureRegistry.getFeaturesByCategory(PdfOperationCategory.editing),
      'Security & Protection': FeatureRegistry.getFeaturesByCategory(PdfOperationCategory.security),
    };

    List<Widget> sections = [];

    categories.forEach((categoryName, tools) {
      final filteredTools = tools.where((f) {
        if (_searchQuery.isNotEmpty) {
          return f.title.toLowerCase().contains(_searchQuery) || f.description.toLowerCase().contains(_searchQuery);
        }
        if (selectedSection == 'All Tools') return true;
        if (selectedSection.toLowerCase() == categoryName.toLowerCase()) return true;
        if (selectedSection.toLowerCase() == f.title.toLowerCase()) return true;
        return false;
      }).toList();

      if (filteredTools.isEmpty && _searchQuery.isNotEmpty) return;
      if (selectedSection != 'All Tools' && selectedSection.toLowerCase() != categoryName.toLowerCase() && !_searchQuery.isNotEmpty) {
        if (!filteredTools.any((f) => f.title.toLowerCase() == selectedSection.toLowerCase())) {
          return;
        }
      }

      sections.add(
        Text(
          categoryName,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white70),
        ),
      );
      sections.add(const SizedBox(height: 12));
      sections.add(
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 2.1,
          ),
          itemCount: filteredTools.length,
          itemBuilder: (context, index) {
            final tool = filteredTools[index];
            return _buildToolCard(tool);
          },
        ),
      );
      sections.add(const SizedBox(height: 32));
    });

    return sections;
  }

  Widget _buildToolCard(PdfFeature feature) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF28282B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF353538), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _openFeature(feature),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                AppToolIcon(
                  featureId: feature.id,
                  badgeText: feature.badgeText,
                  defaultIcon: Icons.picture_as_pdf,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feature.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        feature.subtitle ?? feature.description,
                        style: const TextStyle(fontSize: 10, color: Colors.white54),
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
        const Text('Recent Files', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF262629),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF333336), width: 1),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentFiles.length,
              separatorBuilder: (_, _) => const Divider(color: Color(0xFF333336), height: 1),
              itemBuilder: (context, index) {
                final file = _recentFiles[index];
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.picture_as_pdf, color: Color(0xFFE53935), size: 22),
                  title: Text(file.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 13)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${(file.size / (1024 * 1024)).toStringAsFixed(1)} MB', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      const SizedBox(width: 24),
                      Text(
                        index == 0 ? 'Today, 11:45 AM' : index == 1 ? 'Yesterday, 4:20 PM' : index == 2 ? 'Yesterday, 9:12 AM' : '2 days ago',
                        style: const TextStyle(color: Colors.white38, fontSize: 11),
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
        style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
      ),
    );
  }
}
