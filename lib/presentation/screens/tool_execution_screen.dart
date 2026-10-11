import 'dart:io';
import 'package:flutter/material.dart';
import '../../domain/models/pdf_operation.dart';
import '../../services/file_manager_service.dart';
import '../../services/pdf_engine_service.dart';
import 'pdf_viewer_screen.dart';

class ToolExecutionScreen extends StatefulWidget {
  final PdfFeature feature;

  const ToolExecutionScreen({super.key, required this.feature});

  @override
  State<ToolExecutionScreen> createState() => _ToolExecutionScreenState();
}

class _ToolExecutionScreenState extends State<ToolExecutionScreen> {
  String? _selectedFilePath;
  List<String> _selectedFilePaths = [];
  bool _isProcessing = false;
  PdfOperationResult? _result;
  
  // Preparation states
  String _documentColorMode = 'Original';
  bool _isCropped = false;
  bool _isEdited = false;
  bool _isEnhanced = false;
  String _editAnnotation = '';

  // Configuration controllers
  final TextEditingController _paramController = TextEditingController(text: 'CONFIDENTIAL');
  final TextEditingController _passwordController = TextEditingController(text: 'secret123');
  int _rotateAngle = 90;
  String _compressionMode = 'basic';
  String _wordFormat = 'docx';
  bool _drawSignature = true;

  @override
  void dispose() {
    _paramController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickInputFile() async {
    final path = await FileManagerService.pickFile();
    if (path != null) {
      setState(() {
        if (widget.feature.id == 'merge_pdf') {
          _selectedFilePaths.add(path);
        }
        _selectedFilePath = path;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Loaded document: ${path.split('/').last}')),
      );
    } else if (mounted) {
      // A cancelled or failed picker must not silently substitute a sample file.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No file selected. Please choose a document and try again.')),
      );
    }
  }

  Future<void> _executeTool() async {
    if (_selectedFilePath == null && _selectedFilePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload an input document first.')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _result = null;
    });

    Map<String, dynamic> params = {
      'colorMode': _documentColorMode,
      'cropped': _isCropped,
      'edited': _isEdited,
      'enhanced': _isEnhanced,
      'annotation': _editAnnotation,
    };

    if (widget.feature.id == 'watermark_pdf') {
      params['text'] = _paramController.text;
    } else if (widget.feature.id == 'rotate_pdf') {
      params['angle'] = _rotateAngle;
    } else if (widget.feature.id == 'protect_pdf' || widget.feature.id == 'unlock_pdf') {
      params['password'] = _passwordController.text;
    } else if (widget.feature.id == 'merge_pdf') {
      params['paths'] = _selectedFilePaths.isNotEmpty ? _selectedFilePaths : [_selectedFilePath!];
    } else if (widget.feature.id == 'compress_pdf') {
      params['mode'] = _compressionMode;
    } else if (widget.feature.id == 'pdf_to_word') {
      params['format'] = _wordFormat;
    } else if (widget.feature.id == 'sign_pdf') {
      params['draw'] = _drawSignature;
    }

    final request = PdfOperationRequest(
      featureId: widget.feature.id,
      inputPath: _selectedFilePath ?? (_selectedFilePaths.isNotEmpty ? _selectedFilePaths.first : ''),
      parameters: params,
    );

    PdfOperationResult res;
    try {
      res = await PdfEngineService.executeOperation(request);

      if (res.success && res.outputBytes != null) {
        final savedFile = await FileManagerService.saveOutputBytes(
          res.outputBytes!,
          res.outputName ?? 'output.pdf',
        );
        if (savedFile == null) {
          res = PdfOperationResult(
            success: false,
            message: 'The operation completed, but the output could not be saved. Check device storage permissions and available space.',
          );
        } else {
          res = PdfOperationResult(
            success: true,
            message: '${res.message} Saved output to ${savedFile.path}',
            outputPath: savedFile.path,
            outputBytes: res.outputBytes,
            outputName: res.outputName,
            originalSize: res.originalSize,
            compressedSize: res.compressedSize,
            metadata: res.metadata,
          );
        }
      }
    } catch (_) {
      res = PdfOperationResult(
        success: false,
        message: 'The operation could not be completed. Please try again with a valid input file.',
      );
    }

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _result = res;
    });
  }

  void _showEditDialog() {
    final ctrl = TextEditingController(text: _editAnnotation);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Document Text / Annotation'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Enter text or annotation to embed...'),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _editAnnotation = ctrl.text;
                _isEdited = true;
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Document edits saved successfully!')));
            },
            child: const Text('Save Edits'),
          ),
        ],
      ),
    );
  }

  void _showColorModeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Document Color'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['Original', 'Grayscale (B&W)', 'High Contrast', 'Sepia'].map((mode) {
            return RadioListTile<String>(
              title: Text(mode),
              value: mode,
              groupValue: _documentColorMode,
              onChanged: (val) {
                setState(() => _documentColorMode = val ?? 'Original');
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Color mode updated to: $_documentColorMode')));
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasFile = _selectedFilePath != null || _selectedFilePaths.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        title: Text(widget.feature.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    children: [
                      Text(widget.feature.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF111827)), textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Text(widget.feature.description, style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)), textAlign: TextAlign.center),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Upload Dropzone
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE53935).withOpacity(0.4), width: 2),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.1), shape: BoxShape.circle),
                        child: const Icon(Icons.cloud_upload_rounded, color: Color(0xFFE53935), size: 36),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        !hasFile ? 'Choose file or drop PDF, Image, Word here' : 'Uploaded: ${_selectedFilePath?.split('/').last ?? "${_selectedFilePaths.length} files"}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1F2937)),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      const Text('100% secure, offline document preparation', style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: _pickInputFile,
                        icon: const Icon(Icons.folder_open_rounded),
                        label: Text(!hasFile ? 'Upload Document' : 'Change Document'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53935),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                ),

                // DOCUMENT PREPARATION STAGE
                if (hasFile) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.4), width: 1.5),
                      boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                              child: const Icon(Icons.auto_fix_high_rounded, color: Colors.blue, size: 20),
                            ),
                            const SizedBox(width: 10),
                            const Text('Document Preparation Toolbar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text('Prepare, edit, and enhance your document before processing:', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _showEditDialog,
                              icon: const Icon(Icons.edit_rounded, size: 16, color: Color(0xFF1D4ED8)),
                              label: Text(_isEdited ? 'Edit Document (Saved)' : 'Edit Document', style: const TextStyle(color: Color(0xFF1D4ED8))),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: _isEdited ? Colors.blue.shade50 : Colors.white,
                                side: const BorderSide(color: Color(0xFF3B82F6)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                setState(() => _isCropped = !_isCropped);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isCropped ? 'Document cropped & margins trimmed!' : 'Crop reset.')));
                              },
                              icon: const Icon(Icons.crop_rounded, size: 16, color: Color(0xFF059669)),
                              label: Text(_isCropped ? 'Crop Document (Applied)' : 'Crop Document', style: const TextStyle(color: Color(0xFF059669))),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: _isCropped ? Colors.green.shade50 : Colors.white,
                                side: const BorderSide(color: Color(0xFF10B981)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _showColorModeDialog,
                              icon: const Icon(Icons.palette_rounded, size: 16, color: Color(0xFF7C3AED)),
                              label: Text('Color: $_documentColorMode', style: const TextStyle(color: Color(0xFF7C3AED))),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.purple.shade50,
                                side: const BorderSide(color: Color(0xFF8B5CF6)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                setState(() => _isEnhanced = !_isEnhanced);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isEnhanced ? 'Document scanned & contrast enhanced!' : 'Scan enhancement reset.')));
                              },
                              icon: const Icon(Icons.document_scanner_rounded, size: 16, color: Color(0xFFD97706)),
                              label: Text(_isEnhanced ? 'Scan / Enhance (Active)' : 'Scan Document (Camera)', style: const TextStyle(color: Color(0xFFD97706))),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: _isEnhanced ? Colors.amber.shade50 : Colors.white,
                                side: const BorderSide(color: Color(0xFFF59E0B)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Configuration Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tool Configuration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                        const SizedBox(height: 12),
                        _buildSmallpdfToolConfiguration(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Execute Button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _executeTool,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF111827),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _isProcessing
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                                SizedBox(width: 12),
                                Text('Processing Document...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              ],
                            )
                          : Text('Finish & Download ${widget.feature.title}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],

                // Results Section
                if (_result != null) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _result!.success ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _result!.success ? const Color(0xAEE6F4EA) : const Color(0xFFFCA5A5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(_result!.success ? Icons.check_circle_rounded : Icons.error_rounded, color: _result!.success ? const Color(0xFF059669) : const Color(0xFFDC2626), size: 24),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _result!.message,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _result!.success ? const Color(0xFF065F46) : const Color(0xFF991B1B)),
                              ),
                            ),
                          ],
                        ),
                        if (_result!.success && _result!.originalSize != null) ...[
                          const SizedBox(height: 12),
                          Text('Original Size: ${(_result!.originalSize! / 1024).toStringAsFixed(1)} KB', style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563))),
                          if (_result!.compressedSize != null)
                            Text('Output Size: ${(_result!.compressedSize! / 1024).toStringAsFixed(1)} KB', style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563))),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () {
                              if (_result!.outputPath != null || _result!.outputBytes != null) {
                                FileManagerService.saveOutputBytes(_result!.outputBytes!, _result!.outputName ?? 'result.pdf').then((file) {
                                  if (file != null && mounted) {
                                    Navigator.push(context, MaterialPageRoute(builder: (_) => PdfViewerScreen(filePath: file.path)));
                                  }
                                });
                              }
                            },
                            icon: const Icon(Icons.visibility_rounded),
                            label: const Text('Preview & Download Result'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSmallpdfToolConfiguration() {
    switch (widget.feature.id) {
      case 'compress_pdf':
        return Column(
          children: [
            RadioListTile<String>(
              title: const Text('Basic Compression', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Good quality, smaller file size'),
              value: 'basic',
              groupValue: _compressionMode,
              onChanged: (val) => setState(() => _compressionMode = val ?? 'basic'),
            ),
            RadioListTile<String>(
              title: const Text('Strong Compression', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('High compression, smaller size, lower image quality'),
              value: 'strong',
              groupValue: _compressionMode,
              onChanged: (val) => setState(() => _compressionMode = val ?? 'strong'),
            ),
          ],
        );
      case 'pdf_to_word':
        return Column(
          children: [
            RadioListTile<String>(
              title: const Text('Convert to Word (.docx)', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Preserves layout and paragraphs'),
              value: 'docx',
              groupValue: _wordFormat,
              onChanged: (val) => setState(() => _wordFormat = val ?? 'docx'),
            ),
          ],
        );
      case 'sign_pdf':
        return CheckboxListTile(
          title: const Text('Add Cryptographic Timestamp & Seal', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Embed cryptographic signature verification'),
          value: _drawSignature,
          onChanged: (val) => setState(() => _drawSignature = val ?? true),
        );
      case 'watermark_pdf':
        return TextField(
          controller: _paramController,
          decoration: InputDecoration(
            labelText: 'Watermark Text Stamp',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
          ),
        );
      case 'rotate_pdf':
        return DropdownButtonFormField<int>(
          value: _rotateAngle,
          decoration: InputDecoration(
            labelText: 'Rotation Angle',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
          ),
          items: const [
            DropdownMenuItem(value: 90, child: Text('90° Clockwise')),
            DropdownMenuItem(value: 180, child: Text('180°')),
            DropdownMenuItem(value: 270, child: Text('270° Clockwise')),
          ],
          onChanged: (val) => setState(() => _rotateAngle = val ?? 90),
        );
      case 'protect_pdf':
      case 'unlock_pdf':
        return TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'Document Password',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
          ),
        );
      default:
        return const Text('Standard configuration applied automatically offline.', style: TextStyle(fontStyle: FontStyle.italic, color: Color(0xFF6B7280)));
    }
  }
}
