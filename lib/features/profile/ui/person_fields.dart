import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../shared/inputs.dart';
import '../data/profile_repository.dart';

/// What someone may tell about themselves, while it is being filled in.
class PersonDraft {
  PersonDraft(Me? me)
    : gender = me?.gender,
      place = TextEditingController(text: me?.birthPlace),
      born = me?.birthDate;

  Gender? gender;
  final TextEditingController place;
  DateTime? born;

  /// As the API takes it: an empty text clears.
  Map<String, Object?> get fields => {
    'gender': gender?.name ?? '',
    'birth_place': place.text.trim(),
    'birth_date': switch (born) {
      final day? => apiDate(day),
      null => '',
    },
  };
}

/// None of these has to be filled in.
class PersonFields extends StatefulWidget {
  const PersonFields(this.draft, {super.key, this.errors = const {}});

  final PersonDraft draft;
  final Map<String, String> errors;

  @override
  State<PersonFields> createState() => _PersonFieldsState();
}

class _PersonFieldsState extends State<PersonFields> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Choices(
          label: 'Jenis kelamin (opsional), untuk sapaan',
          options: [
            for (final g in Gender.values) (g, '${g.label} (${g.title})', null),
          ],
          selected: draft.gender,
          // A second tap takes it back.
          onSelect: (gender) => setState(
            () => draft.gender = gender == draft.gender ? null : gender,
          ),
          error: widget.errors['gender'],
        ),
        TextFormField(
          controller: draft.place,
          decoration: InputDecoration(
            labelText: 'Tempat lahir (opsional)',
            hintText: 'Kota atau kabupaten',
            errorText: widget.errors['birth_place'],
          ),
          maxLength: 60,
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => null,
          textCapitalization: TextCapitalization.words,
        ),
        DayRow(
          draft.born,
          label: 'Tanggal lahir (opsional)',
          empty: 'Pilih tanggal',
          first: DateTime(1900),
          last: DateUtils.dateOnly(DateTime.now()),
          start: DateTime(2000),
          byYear: true,
          onChanged: (day) => setState(() => draft.born = day),
        ),
        if (widget.errors['birth_date'] case final error?) ErrorLine(error),
      ],
    );
  }
}
