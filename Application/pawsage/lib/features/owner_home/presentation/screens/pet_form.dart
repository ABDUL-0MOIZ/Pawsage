part of 'pet_management_screen.dart';

class _PetForm extends StatefulWidget {
  const _PetForm({
    required this.pet,
    required this.store,
    required this.onSave,
    required this.onCancel,
    this.choosePhoto,
  });
  final Pet? pet;
  final PetStore store;
  final Future<void> Function(String) onSave;
  final VoidCallback onCancel;
  final Future<XFile?> Function()? choosePhoto;
  @override
  State<_PetForm> createState() => _PetFormState();
}

class _PetFormState extends State<_PetForm> {
  final form = GlobalKey<FormState>();
  final fields = <String, dynamic>{};
  late String species = widget.pet?.species ?? 'Cat';
  XFile? photo;
  Uint8List? preview;
  bool busy = false;
  String? error;

  Future<void> choose() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final file =
          await (widget.choosePhoto?.call() ??
              ImagePicker().pickImage(
                source: ImageSource.gallery,
                maxWidth: 1000,
                imageQuality: 85,
                requestFullMetadata: false,
              ));
      if (file == null) return;
      if (await file.length() > 5242880 ||
          !RegExp(
            r'\.(png|jpe?g|webp)$',
            caseSensitive: false,
          ).hasMatch(file.name)) {
        throw const FormatException();
      }
      final bytes = await file.readAsBytes();
      final decoded = await decodeImageFromList(bytes);
      decoded.dispose();
      if (mounted) {
        setState(() {
          photo = file;
          preview = bytes;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Choose a JPG, PNG or WebP photo up to 5 MB.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final id = await widget.store.savePet(widget.pet?.id, {
        ...fields,
        'species': species,
      }, photo);
      if (mounted) await widget.onSave(id);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error =
              'Could not save this pet. Check your connection and try again.';
        });
      }
    }
  }

  Widget field(
    String key,
    String label,
    Object? initial, {
    bool number = false,
  }) {
    return TextFormField(
      initialValue: initial?.toString(),
      textInputAction: key == 'weight'
          ? TextInputAction.done
          : TextInputAction.next,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: label, errorMaxLines: 5),
      validator: (raw) {
        final text = raw?.trim() ?? '';
        if (text.isEmpty) return 'Enter $label';
        if (text.length > 80) return 'Use up to 80 characters';
        if (number) {
          final n = double.tryParse(text);
          if (n == null ||
              !n.isFinite ||
              n < 0 ||
              (key == 'weight' && n == 0)) {
            return key == 'weight'
                ? 'Enter a weight greater than zero in kg'
                : 'Enter an age of zero or more years';
          }
        }
        return null;
      },
      onSaved: (value) =>
          fields[key] = number ? double.parse(value!.trim()) : value!.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pet;
    return AbsorbPointer(
      absorbing: busy,
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            if (preview != null)
              Image.memory(
                preview!,
                height: 136,
                semanticLabel: 'Selected photo for this pet',
              ),
            TextButton.icon(
              onPressed: choose,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(
                p?.photo == null && preview == null
                    ? 'Add photo (optional)'
                    : 'Change photo',
              ),
            ),
            field('name', 'Pet Name', p?.name),
            const Text('Species'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Cat', label: Text('Cat')),
                ButtonSegment(value: 'Dog', label: Text('Dog')),
              ],
              selected: {species},
              onSelectionChanged: (choice) =>
                  setState(() => species = choice.single),
            ),
            field('breed', 'Breed', p?.breed),
            field('age', 'Age in years', p?.age, number: true),
            field('weight', 'Weight in kg', p?.weight, number: true),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            AppButton(label: 'Save Pet', isLoading: busy, onPressed: save),
            TextButton(onPressed: widget.onCancel, child: const Text('Cancel')),
          ],
        ),
      ),
    );
  }
}
