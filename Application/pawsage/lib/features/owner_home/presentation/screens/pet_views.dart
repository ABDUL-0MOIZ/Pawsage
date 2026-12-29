part of 'owner_home_screen.dart';

extension _Views on _WorkspaceState {
  Widget heading(String text, {bool small = false}) => Semantics(
    header: true,
    child: Text(
      text,
      style: small
          ? const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      )
          : Theme.of(context).textTheme.headlineMedium,
    ),
  );
  Widget panel(List<Widget> children, {VoidCallback? tap}) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: tap,
      child: Padding(
        padding: EdgeInsets.all(page == _Page.home ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: children,
        ),
      ),
    ),
  );
  Widget row(String title, String subtitle, [VoidCallback? tap]) => panel([
    Row(
      children: [
        Expanded(child: heading(title, small: true)),
        if (tap != null)
          const Icon(Icons.chevron_right, color: AppColors.primary),
      ],
    ),
    Text(subtitle),
  ], tap: tap);
  Widget summary(Pet p, {bool choose = false}) {
    final active = p.id == selected;
    final photo = p.photo;
    const icon = Icon(Icons.pets, color: AppColors.primary, size: 30);
    return Semantics(
      selected: active,
      button: choose,
      child: panel([
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 66,
                height: 66,
                color: AppColors.primarySoft,
                child: photo == null
                    ? icon
                    : FutureBuilder<Uint8List>(
                  key: ValueKey(photo),
                  future: photos.putIfAbsent(
                    photo,
                        () => widget.store.photoBytes(photo),
                  ),
                  builder: (_, s) => s.hasData
                      ? Image.memory(
                    s.data!,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => icon,
                  )
                      : icon,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 21,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          active ? 'Selected' : 'Select',
                          style: const TextStyle(
                            color: _teal,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    page == _Page.home
                        ? '${p.species} · ${p.breed} · ${p.age} ${p.age == 1 ? "year" : "years"}'
                        : '${p.species} · ${p.breed} · ${p.age} years · ${p.weight} kg',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ], tap: choose ? () => selectPet(p.id) : null),
    );
  }

  // PID5 uses a lighter teal than the shared app theme.
  static const _teal = Color(0xFF14665E);

  Widget _petAction(String label, _Page target) => Expanded(
    child: TextButton(
      onPressed: () => go(target),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: target == _Page.switchPet ? Colors.white : Colors.transparent,
        foregroundColor: target == _Page.switchPet ? _teal : AppColors.textSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );

  Widget _care(String title, String detail, VoidCallback? open) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: open,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 78),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(title, style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    )),
                    Text(open == null ? 'Coming soon' : detail,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              if (open != null) const Icon(Icons.chevron_right, color: _teal),
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _home() {
    final PetAction? schedule = widget.onSchedule ??
        (dashboardEnabled ? (BuildContext context, String id) => openVaccines(id) : null);
    final PetAction? history = widget.onHistory ??
        (dashboardEnabled ? (BuildContext context, String id) => openHistory(id) : null);
    return [
      Semantics(
        header: true,
        child: const Text('My pets', style: TextStyle(
          fontSize: 27, height: 1.2, fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        )),
      ),
      Text(
        pets.isEmpty ? 'Your pet profiles will appear here.'
            : 'Choose a pet to see their care records.',
        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
      ),
      if (pets.isEmpty) ...[
        const SizedBox(height: 42),
        heading('Add your first pet', small: true),
        const Text('Create a profile to keep feeding guidance and vaccination dates together.'),
        const SizedBox(height: 20),
      ] else ...[
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: summary(pet),
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            _petAction('Switch Pet', _Page.switchPet),
            _petAction('Edit Pet', _Page.edit),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: heading('Care for ${pet.name}', small: true),
        ),
        _care('Feeding Guide', 'Suitable foods and foods to avoid',
                () => go(_Page.guide)),
        _care('Vaccination Schedule', 'Next dose and reminders',
            schedule == null ? null : () => schedule(context, pet.id)),
        _care('Health History', 'Visits, treatments and vaccinations',
            history == null ? null : () => history(context, pet.id)),
      ],
      FilledButton(
        onPressed: () => go(_Page.add),
        style: FilledButton.styleFrom(
          backgroundColor: _teal,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: const Text('Add Pet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    ];
  }

  Widget action(String title, _Page target) =>
      AppButton(label: title, onPressed: () => go(target));
  List<Widget> content() {
    final add = action('Add Pet', _Page.add);

    switch (page) {
      case _Page.home:
        return _home();
      case _Page.switchPet:
        return [
          heading('Switch Pet'),
          const Text('Select a pet to update all care screens.'),
          for (final p in pets) summary(p, choose: true),
          add,
        ];
      case _Page.guide:
        final cat = pet.species == 'Cat';
        return [
          heading('Feeding Guide'),
          summary(pet),
          heading('Suitable Foods', small: true),
          row(
            cat ? 'Complete cat food' : 'Complete dog food',
            'Choose a formula for your ${pet.species.toLowerCase()}’s life stage.',
          ),
          row('Plain cooked chicken', 'Boneless and unseasoned.'),
          heading('Foods to Avoid', small: true),
          row('Onion and garlic', 'Including powders and sauces.'),
          row('Chocolate and caffeine', 'Keep drinks and sweets out of reach.'),
          if (!cat)
            row(
              'Grapes and raisins',
              'Keep fresh and dried grapes out of reach.',
            ),
          const Text('Ask your veterinarian about individual feeding needs.'),
        ];
      case _Page.add:
      case _Page.edit:
        return [
          heading(page == _Page.add ? 'Add Pet' : 'Edit Pet'),
          if (page == _Page.edit) summary(pet),
          _PetForm(
            pet: page == _Page.edit ? pet : null,
            store: widget.store,
            onSave: saved,
            onCancel: back,
            choosePhoto: widget.choosePhoto,
          ),
        ];
    }
  }
}


