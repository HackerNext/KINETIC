import 'package:flutter/material.dart';
import '../models/cat_models.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';

Future<CatProfile?> showCatAdoptionDialog(
  BuildContext context,
  KineticController controller, {
  bool isFirstFocusSession = false,
}) {
  return showModalBottomSheet<CatProfile>(
    context: context,
    backgroundColor: BrutalColors.bgPitch,
    isScrollControlled: true,
    isDismissible: !isFirstFocusSession,
    enableDrag: !isFirstFocusSession,
    builder: (ctx) => _CatAdoptionSheet(
      controller: controller,
      isFirstFocusSession: isFirstFocusSession,
    ),
  );
}

class _CatAdoptionSheet extends StatefulWidget {
  final KineticController controller;
  final bool isFirstFocusSession;

  const _CatAdoptionSheet({
    required this.controller,
    required this.isFirstFocusSession,
  });

  @override
  State<_CatAdoptionSheet> createState() => _CatAdoptionSheetState();
}

class _CatAdoptionSheetState extends State<_CatAdoptionSheet> {
  CatBreed _selectedBreed = CatBreed.persian;
  final TextEditingController _nameController = TextEditingController();
  CatProfile? _adoptedPreview;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _adoptNow() async {
    final created = await widget.controller.adoptCat(
      breed: _selectedBreed,
      name: _nameController.text,
    );
    if (!mounted) return;
    setState(() => _adoptedPreview = created);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
          decoration: const BoxDecoration(
            color: BrutalColors.bgPitch,
            border: Border(
              top: BorderSide(color: BrutalColors.accentYellow, width: 3),
            ),
          ),
          child: _adoptedPreview != null
              ? _buildRevealView(_adoptedPreview!)
              : _buildBreedPicker(),
        ),
      ),
    );
  }

  Widget _buildBreedPicker() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            BrutalBadge(
              label: widget.isFirstFocusSession
                  ? 'FIRST FOCUS SESSION · ADOPT'
                  : 'ADOPT NEW KITTEN',
              backgroundColor: BrutalColors.accentYellow,
              textColor: BrutalColors.pureBlack,
              borderColor: BrutalColors.pureBlack,
            ),
            const Spacer(),
            if (!widget.isFirstFocusSession)
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Icon(Icons.close, color: BrutalColors.starkWhite),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text('CHOOSE YOUR CAT BREED', style: BrutalTypography.display(22)),
        const SizedBox(height: 4),
        Text(
          'Your Day-1 newborn kitten will receive a randomized natural coat color, distinctive eyes (like blue or odd-eyed), and unique personality.',
          style: BrutalTypography.body(12, color: BrutalColors.mutedGray),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: BrutalColors.surfaceCharcoal,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: BrutalColors.starkWhite, width: 2),
          ),
          child: TextField(
            controller: _nameController,
            style: BrutalTypography.mono(13),
            maxLength: 16,
            decoration: InputDecoration(
              counterText: '',
              hintText: 'NAME YOUR KITTEN (OPTIONAL)...',
              hintStyle: BrutalTypography.mono(11, color: BrutalColors.mutedGray),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: CatBreed.values.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, idx) {
              final breed = CatBreed.values[idx];
              final selected = breed == _selectedBreed;
              return BrutalCard(
                padding: const EdgeInsets.all(12),
                backgroundColor: selected
                    ? BrutalColors.accentYellow
                    : BrutalColors.surfaceCharcoal,
                borderColor:
                    selected ? BrutalColors.pureBlack : BrutalColors.starkWhite,
                onTap: () => setState(() => _selectedBreed = breed),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            breed.displayName.toUpperCase(),
                            style: BrutalTypography.mono(
                              13,
                              color: selected
                                  ? BrutalColors.pureBlack
                                  : BrutalColors.starkWhite,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            breed.tagline,
                            style: BrutalTypography.body(
                              11,
                              color: selected
                                  ? BrutalColors.pureBlack
                                  : BrutalColors.mutedGray,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected
                          ? BrutalColors.pureBlack
                          : BrutalColors.starkWhite,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        BrutalButton(
          fullWidth: true,
          backgroundColor: BrutalColors.accentMint,
          onPressed: _adoptNow,
          child: Text(
            widget.isFirstFocusSession
                ? 'ADOPT KITTEN & START FOCUS →'
                : 'ADOPT DAY-1 KITTEN →',
            style: BrutalTypography.mono(
              13,
              color: BrutalColors.pureBlack,
              weight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRevealView(CatProfile cat) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrutalBadge(
          label: 'DAY 1 · NEWBORN ARRIVED',
          backgroundColor: BrutalColors.accentMint,
          textColor: BrutalColors.pureBlack,
          borderColor: BrutalColors.pureBlack,
        ),
        const SizedBox(height: 14),
        Text(cat.name.toUpperCase(), style: BrutalTypography.display(28)),
        const SizedBox(height: 14),
        BrutalCard(
          borderColor: BrutalColors.accentYellow,
          child: Column(
            children: [
              _TraitRow(label: 'BREED', value: cat.breed.displayName),
              const Divider(color: Color(0xFF2A2A2A), height: 18),
              _TraitRow(
                label: 'NATURAL COAT',
                value: cat.coat.displayName,
                swatch: cat.coat.baseColor,
              ),
              const Divider(color: Color(0xFF2A2A2A), height: 18),
              _TraitRow(
                label: 'GENETIC EYES',
                value: cat.eyeType.displayName,
                swatch: cat.eyeType.leftEyeColor,
                swatch2: cat.eyeType.rightEyeColor,
              ),
              const Divider(color: Color(0xFF2A2A2A), height: 18),
              _TraitRow(label: 'PERSONALITY', value: cat.personality.displayName),
              const Divider(color: Color(0xFF2A2A2A), height: 18),
              const _TraitRow(
                label: 'BIOLOGICAL STAGE',
                value: 'Day 1 Newborn (Eyes closed until Day 11)',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        BrutalButton(
          fullWidth: true,
          backgroundColor: BrutalColors.accentYellow,
          onPressed: () => Navigator.of(context).pop(cat),
          child: Text(
            widget.isFirstFocusSession
                ? 'BEGIN FOCUS SESSION →'
                : 'MEET IN 3D SANCTUARY →',
            style: BrutalTypography.mono(
              13,
              color: BrutalColors.pureBlack,
              weight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _TraitRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? swatch;
  final Color? swatch2;

  const _TraitRow({
    required this.label,
    required this.value,
    this.swatch,
    this.swatch2,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: BrutalTypography.mono(10, color: BrutalColors.mutedGray),
        ),
        const Spacer(),
        if (swatch != null) ...[
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: swatch,
              shape: BoxShape.circle,
              border: Border.all(color: BrutalColors.starkWhite, width: 1.5),
            ),
          ),
          if (swatch2 != null && swatch2 != swatch) ...[
            const SizedBox(width: 4),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: swatch2,
                shape: BoxShape.circle,
                border: Border.all(color: BrutalColors.starkWhite, width: 1.5),
              ),
            ),
          ],
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: BrutalTypography.mono(11, color: BrutalColors.starkWhite),
          ),
        ),
      ],
    );
  }
}
