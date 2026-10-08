import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../ai/data/models/clothing_analysis_model.dart';
import '../../../ai/presentation/providers/ai_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/create_wardrobe_item_request.dart';
import '../../data/models/wardrobe_enums.dart';
import '../providers/wardrobe_providers.dart';

class WardrobeAddItemScreen extends ConsumerStatefulWidget {
  const WardrobeAddItemScreen({
    this.userId,
    super.key,
  });

  final String? userId;

  @override
  ConsumerState<WardrobeAddItemScreen> createState() =>
      _WardrobeAddItemScreenState();
}

class _WardrobeAddItemScreenState extends ConsumerState<WardrobeAddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();

  XFile? _selectedImage;
  bool _isAnalyzingImage = false;

  late final TextEditingController _nameController;
  late final TextEditingController _subcategoryController;
  late final TextEditingController _primaryColorController;
  late final TextEditingController _secondaryColorController;
  late final TextEditingController _materialController;
  late final TextEditingController _sizeController;
  late final TextEditingController _brandController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _currencyController;
  late final TextEditingController _notesController;

  WardrobeCategory _category = WardrobeCategory.tops;
  WardrobePattern _pattern = WardrobePattern.solid;
  WardrobeStyle? _style = WardrobeStyle.casual;
  int? _formality = 2;
  final Set<WardrobeSeason> _seasons = {WardrobeSeason.allSeason};
  final Set<WardrobeOccasion> _occasions = {WardrobeOccasion.casual};
  DateTime? _purchaseDate;
  bool _isFavorite = false;
  bool _isSubmitting = false;

  static const _commonColors = [
    'Black',
    'White',
    'Navy',
    'Grey',
    'Beige',
    'Olive',
    'Brown',
    'Cream',
    'Charcoal',
    'Blue',
  ];

  static const _categorySubcategories = <WardrobeCategory, List<String>>{
    WardrobeCategory.tops: ['T-Shirt', 'Shirt', 'Polo', 'Sweater', 'Hoodie', 'Overshirt'],
    WardrobeCategory.bottoms: ['Jeans', 'Chinos', 'Cargo Pants', 'Shorts', 'Trousers'],
    WardrobeCategory.outerwear: ['Denim Jacket', 'Bomber', 'Blazer', 'Overcoat', 'Windbreaker'],
    WardrobeCategory.footwear: ['Sneakers', 'Boots', 'Loafers', 'Sandals', 'Dress Shoes'],
    WardrobeCategory.accessories: ['Cap', 'Watch', 'Belt', 'Tote Bag', 'Beanie', 'Sunglasses'],
  };

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _subcategoryController = TextEditingController();
    _primaryColorController = TextEditingController(text: 'Black');
    _secondaryColorController = TextEditingController();
    _materialController = TextEditingController();
    _sizeController = TextEditingController();
    _brandController = TextEditingController();
    _purchasePriceController = TextEditingController();
    _currencyController = TextEditingController(text: 'IDR');
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subcategoryController.dispose();
    _primaryColorController.dispose();
    _secondaryColorController.dispose();
    _materialController.dispose();
    _sizeController.dispose();
    _brandController.dispose();
    _purchasePriceController.dispose();
    _currencyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (picked != null) {
        setState(() {
          _selectedImage = picked;
          _isAnalyzingImage = true;
        });

        try {
          final analysis = await ref
              .read(aiRepositoryProvider)
              .analyzeClothing(
                filePath: picked.path,
                filename: picked.name,
              );

          if (mounted) {
            setState(() {
              _applyAiAnalysis(analysis);
              _isAnalyzingImage = false;
            });
          }
        } catch (err) {
          debugPrint('AI vision analysis error: $err');
          if (mounted) {
            setState(() {
              _isAnalyzingImage = false;
              if (_nameController.text.trim().isEmpty) {
                final sub = _categorySubcategories[_category]?.first ?? 'Item';
                _nameController.text = '${_primaryColorController.text} $sub';
              }
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not access image: $e')),
        );
      }
    }
  }

  void _applyAiAnalysis(ClothingAnalysisModel analysis) {
    if (analysis.name.isNotEmpty) {
      _nameController.text = analysis.name;
    }
    if (analysis.subcategory.isNotEmpty) {
      _subcategoryController.text = analysis.subcategory;
    }
    if (analysis.primaryColor.isNotEmpty) {
      _primaryColorController.text = analysis.primaryColor;
    }
    if (analysis.secondaryColor != null && analysis.secondaryColor!.isNotEmpty) {
      _secondaryColorController.text = analysis.secondaryColor!;
    }
    if (analysis.material.isNotEmpty) {
      _materialController.text = analysis.material;
    }

    final matchedCategory = WardrobeCategory.values.where(
      (c) => c.name.toUpperCase() == analysis.category.toUpperCase(),
    ).firstOrNull;
    if (matchedCategory != null) {
      _category = matchedCategory;
    }

    final matchedPattern = WardrobePattern.values.where(
      (p) => p.name.toUpperCase() == analysis.pattern.toUpperCase(),
    ).firstOrNull;
    if (matchedPattern != null) {
      _pattern = matchedPattern;
    }

    final targetStyle = analysis.style.replaceAll('_', '').toUpperCase();
    final matchedStyle = WardrobeStyle.values.where(
      (s) =>
          s.name.toUpperCase() == targetStyle ||
          s.name.toUpperCase() == analysis.style.toUpperCase(),
    ).firstOrNull;
    if (matchedStyle != null) {
      _style = matchedStyle;
    }

    _formality = analysis.formality.clamp(1, 5);

    if (analysis.seasons.isNotEmpty) {
      _seasons.clear();
      for (final s in analysis.seasons) {
        final targetSeason = s.replaceAll('_', '').toUpperCase();
        final matched = WardrobeSeason.values.where(
          (val) =>
              val.name.toUpperCase() == targetSeason ||
              val.name.toUpperCase() == s.toUpperCase(),
        ).firstOrNull;
        if (matched != null) {
          _seasons.add(matched);
        }
      }
      if (_seasons.isEmpty) _seasons.add(WardrobeSeason.allSeason);
    }

    if (analysis.occasions.isNotEmpty) {
      _occasions.clear();
      for (final o in analysis.occasions) {
        final targetOccasion = o.replaceAll('_', '').toUpperCase();
        final matched = WardrobeOccasion.values.where(
          (val) =>
              val.name.toUpperCase() == targetOccasion ||
              val.name.toUpperCase() == o.toUpperCase(),
        ).firstOrNull;
        if (matched != null) {
          _occasions.add(matched);
        }
      }
      if (_occasions.isEmpty) _occasions.add(WardrobeOccasion.casual);
    }

    if (_notesController.text.trim().isEmpty && analysis.notes.isNotEmpty) {
      _notesController.text = analysis.notes;
    }
  }

  void _showImageSourceModal() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Add Garment Photo',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take a photo'),
                  subtitle: const Text('Capture with device camera'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  subtitle: const Text('Select an existing photo'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (_selectedImage != null)
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: Colors.red),
                    title: const Text('Remove photo', style: TextStyle(color: Colors.red)),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      setState(() => _selectedImage = null);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickPurchaseDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );

    if (picked != null) {
      setState(() => _purchaseDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final effectiveUserId =
        widget.userId ?? ref.read(authControllerProvider).userId;

    if (effectiveUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User session required')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final repository = ref.read(wardrobeRepositoryProvider);

      final priceText = _purchasePriceController.text.trim();
      final price = priceText.isEmpty ? null : priceText.replaceAll(',', '.');

      final request = CreateWardrobeItemRequest(
        name: _nameController.text.trim(),
        category: _category,
        subcategory: _subcategoryController.text.trim().isEmpty
            ? null
            : _subcategoryController.text.trim(),
        primaryColor: _primaryColorController.text.trim(),
        secondaryColor: _secondaryColorController.text.trim().isEmpty
            ? null
            : _secondaryColorController.text.trim(),
        pattern: _pattern,
        material: _materialController.text.trim().isEmpty
            ? null
            : _materialController.text.trim(),
        style: _style,
        formality: _formality,
        seasons: _seasons.isEmpty ? null : _seasons.toList(),
        occasions: _occasions.isEmpty ? null : _occasions.toList(),
        size: _sizeController.text.trim().isEmpty
            ? null
            : _sizeController.text.trim(),
        brand: _brandController.text.trim().isEmpty
            ? null
            : _brandController.text.trim(),
        purchasePrice: price,
        currency: _currencyController.text.trim().toUpperCase(),
        purchaseDate: _purchaseDate,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      final created = await repository.createItem(request);

      // If an image was selected, upload it
      if (_selectedImage != null) {
        try {
          await repository.uploadImage(
            userId: effectiveUserId,
            itemId: created.id,
            filePath: _selectedImage!.path,
            filename: _selectedImage!.name,
          );
        } catch (uploadError) {
          // Non-fatal if image upload fails after item creation
          debugPrint('Image upload failed: $uploadError');
        }
      }

      // Invalidate wardrobe list controller to refresh cache
      ref.invalidate(wardrobeListControllerProvider(effectiveUserId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added "${created.name}" to your wardrobe'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add item: $e'),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.addGarmentTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // Image Upload Section
            _buildImagePicker(theme),
            const SizedBox(height: 24),

            // AI Insight Banner (when image picked)
            if (_selectedImage != null) _buildAiAnalysisBanner(theme),

            // Basic Information
            _sectionHeader(context.l10n.basicInformation),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: '${context.l10n.garmentNameLabel} *',
                hintText: context.l10n.garmentNameHint,
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Category Selection
            DropdownButtonFormField<WardrobeCategory>(
              initialValue: _category,
              decoration: InputDecoration(
                labelText: '${context.l10n.categoryLabel} *',
                border: const OutlineInputBorder(),
              ),
              items: WardrobeCategory.values.map((cat) {
                return DropdownMenuItem(
                  value: cat,
                  child: Text(_label(cat.name)),
                );
              }).toList(),
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _category = value;
                          _subcategoryController.clear();
                        });
                      }
                    },
            ),
            const SizedBox(height: 12),

            // Subcategory with chips
            TextFormField(
              controller: _subcategoryController,
              decoration: InputDecoration(
                labelText: context.l10n.subcategoryLabel,
                hintText: 'e.g. T-Shirt, Chinos, Denim Jacket',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            _buildSubcategorySuggestions(),
            const SizedBox(height: 20),

            // Color & Material
            _sectionHeader(context.l10n.materialLabel),
            const SizedBox(height: 12),
            TextFormField(
              controller: _primaryColorController,
              decoration: InputDecoration(
                labelText: '${context.l10n.primaryColorLabel} *',
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Primary color is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            _buildColorSuggestions(),
            const SizedBox(height: 16),

            TextFormField(
              controller: _secondaryColorController,
              decoration: InputDecoration(
                labelText: context.l10n.secondaryColorLabel,
                hintText: 'e.g. White, Red accents',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<WardrobePattern>(
              initialValue: _pattern,
              decoration: const InputDecoration(
                labelText: 'Pattern',
                border: OutlineInputBorder(),
              ),
              items: WardrobePattern.values.map((pat) {
                return DropdownMenuItem(
                  value: pat,
                  child: Text(_label(pat.name)),
                );
              }).toList(),
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _pattern = value);
                      }
                    },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _materialController,
              decoration: InputDecoration(
                labelText: context.l10n.materialLabel,
                hintText: 'e.g. 100% Cotton, Linen, Wool',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // Style & Formality
            _sectionHeader('Style & Occasion Context'),
            const SizedBox(height: 12),
            DropdownButtonFormField<WardrobeStyle?>(
              initialValue: _style,
              decoration: const InputDecoration(
                labelText: 'Style',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<WardrobeStyle?>(
                  value: null,
                  child: Text('Not specified'),
                ),
                ...WardrobeStyle.values.map(
                  (s) => DropdownMenuItem<WardrobeStyle?>(
                    value: s,
                    child: Text(_label(s.name)),
                  ),
                ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (val) => setState(() => _style = val),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<int?>(
              initialValue: _formality,
              decoration: const InputDecoration(
                labelText: 'Formality Level (1: Casual → 5: Black Tie)',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Not specified'),
                ),
                ...List.generate(
                  5,
                  (i) => DropdownMenuItem<int?>(
                    value: i + 1,
                    child: Text('${i + 1} - ${_formalityLabel(i + 1)}'),
                  ),
                ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (val) => setState(() => _formality = val),
            ),
            const SizedBox(height: 16),

            Text(
              'Seasons',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: WardrobeSeason.values.map((season) {
                final selected = _seasons.contains(season);
                return FilterChip(
                  label: Text(_label(season.name)),
                  selected: selected,
                  onSelected: _isSubmitting
                      ? null
                      : (val) {
                          setState(() {
                            if (val) {
                              _seasons.add(season);
                            } else {
                              _seasons.remove(season);
                            }
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            Text(
              'Suitable Occasions',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: WardrobeOccasion.values.map((occ) {
                final selected = _occasions.contains(occ);
                return FilterChip(
                  label: Text(_label(occ.name)),
                  selected: selected,
                  onSelected: _isSubmitting
                      ? null
                      : (val) {
                          setState(() {
                            if (val) {
                              _occasions.add(occ);
                            } else {
                              _occasions.remove(occ);
                            }
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Sizing & Purchase Details
            _sectionHeader('${context.l10n.brandLabel} & ${context.l10n.sizeLabel}'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _brandController,
                    decoration: InputDecoration(
                      labelText: context.l10n.brandLabel,
                      hintText: 'e.g. Uniqlo',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _sizeController,
                    decoration: InputDecoration(
                      labelText: context.l10n.sizeLabel,
                      hintText: 'e.g. L, 32',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _purchasePriceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: context.l10n.purchasePriceLabel,
                      hintText: 'e.g. 299000',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _currencyController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Currency',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Purchase Date'),
              subtitle: Text(
                _purchaseDate == null
                    ? 'Not specified'
                    : DateFormat('MMM d, yyyy').format(_purchaseDate!),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: _isSubmitting ? null : _pickPurchaseDate,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mark as Favorite'),
              value: _isFavorite,
              onChanged: _isSubmitting
                  ? null
                  : (val) => setState(() => _isFavorite = val),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Fit, care instructions, or styling tips',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),

            PrimaryButton(
              label: context.l10n.addToWardrobe,
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submit,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker(ThemeData theme) {
    if (_selectedImage != null) {
      return Stack(
        alignment: Alignment.topRight,
        children: [
          Container(
            height: 240,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: theme.colorScheme.surfaceContainerHighest,
            ),
            clipBehavior: Clip.antiAlias,
            child: kIsWeb
                ? Image.network(_selectedImage!.path, fit: BoxFit.cover)
                : Image.file(File(_selectedImage!.path), fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: CircleAvatar(
              backgroundColor: Colors.black87,
              child: IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
                onPressed: _showImageSourceModal,
                tooltip: 'Change image',
              ),
            ),
          ),
        ],
      );
    }

    return InkWell(
      onTap: _showImageSourceModal,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(
            color: theme.colorScheme.outlineVariant,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(16),
          color: theme.colorScheme.surfaceContainerLowest,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Add Garment Photo',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Capture photo or upload from gallery',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiAnalysisBanner(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isAnalyzingImage ? Icons.auto_awesome : Icons.check_circle_outline,
            color: theme.colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAnalyzingImage
                      ? 'AI Vision Analysis...'
                      : 'AI Garment Detection Active',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _isAnalyzingImage
                      ? 'Analyzing garment attributes & color tones'
                      : 'Verified attributes can be fine-tuned before saving',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubcategorySuggestions() {
    final suggestions = _categorySubcategories[_category] ?? [];
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: suggestions.map((sub) {
        return ActionChip(
          label: Text(sub, style: const TextStyle(fontSize: 12)),
          onPressed: () {
            setState(() {
              _subcategoryController.text = sub;
              if (_nameController.text.trim().isEmpty) {
                _nameController.text = '${_primaryColorController.text} $sub';
              }
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildColorSuggestions() {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: _commonColors.map((color) {
        final isSelected =
            _primaryColorController.text.toLowerCase() == color.toLowerCase();
        return ChoiceChip(
          label: Text(color, style: const TextStyle(fontSize: 12)),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _primaryColorController.text = color;
              });
            }
          },
        );
      }).toList(),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
      ),
    );
  }

  static String _formalityLabel(int level) {
    return switch (level) {
      1 => 'Ultra Casual (Loungewear, Gym)',
      2 => 'Casual (Campus, Errands)',
      3 => 'Smart Casual (Dinner, Office)',
      4 => 'Business Formal (Suits, Blazers)',
      5 => 'Black Tie / Evening',
      _ => 'Level $level',
    };
  }

  static String _label(String raw) {
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }
}
