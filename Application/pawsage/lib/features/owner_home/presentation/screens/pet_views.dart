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
  Widget highlightCard(String label, String title, String? subtitle) =>
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(label, style: const TextStyle(color: AppColors.primarySoft)),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle != null)
              Text(subtitle, style: const TextStyle(color: Colors.white)),
          ],
        ),
      );
  Widget panel(List<Widget> children, {VoidCallback? tap}) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                width: 62,
                height: 62,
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
                  Wrap(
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
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${p.species} · ${p.breed} · ${p.age} years · ${p.weight} kg',
                  ),
                ],
              ),
            ),
          ],
        ),
      ], tap: choose ? () => selectPet(p.id) : null),
    );
  }

  Widget link(String title, VoidCallback action) =>
      TextButton(onPressed: action, child: Text(title));
  Widget action(String title, _Page target) =>
      AppButton(label: title, onPressed: () => go(target));
  List<Widget> content() {
    final add = action('Add Pet', _Page.add);

    switch (page) {
      case _Page.home:
        return [
          heading('My pets'),
          if (pets.isEmpty)
            highlightCard(
              'Welcome to Pawsage',
              'Add your first pet',
              'Start with a cat or dog profile.',
            )
          else ...[
            const Text('Choose a pet to see their care records.'),
            summary(pet),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: link('Switch Pet', () => go(_Page.switchPet)),
                  ),
                  Expanded(child: link('Edit Pet', () => go(_Page.edit))),
                ],
              ),
            ),
            heading('Care for ${pet.name}', small: true),
            row(
              'Feeding Guide',
              'Suitable foods and foods to avoid',
              () => go(_Page.guide),
            ),
            if (widget.onSchedule != null)
              row(
                'Vaccination Schedule',
                'Next dose and reminders',
                () => widget.onSchedule!(context, pet.id),
              ),
            if (widget.onHistory != null)
              row(
                'Health History',
                'Visits, treatments and vaccinations',
                () => widget.onHistory!(context, pet.id),
              ),
          ],
          add,
        ];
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
