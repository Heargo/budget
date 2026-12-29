import 'account.dart';
import 'person.dart';

/// The two persons of a joint account and which one is « Moi » on this phone.
typedef JointPeople = ({List<Person> people, String me});

/// Who made an operation, as the lists show it.
typedef DoneBy = ({String name, bool isMe});

/// The persons of [account]. One that never stored any gets identifiers
/// derived from its own, so that every call gives the same ones.
JointPeople jointPeopleOf(Account account) {
  final me = account.myPersonId;
  if (account.people.length == 2 && me != null) {
    return (people: account.people, me: me);
  }
  return (
    people: [
      Person(id: '${account.id}:me', name: ''),
      Person(id: '${account.id}:other', name: ''),
    ],
    me: '${account.id}:me',
  );
}

/// [current] with the given names, trimmed; a null name is kept.
JointPeople renamePeople(
  JointPeople current, {
  String? myName,
  String? otherName,
}) => (
  people: [
    for (final p in current.people)
      Person(
        id: p.id,
        name: (p.id == current.me ? myName : otherName)?.trim() ?? p.name,
      ),
  ],
  me: current.me,
);

/// The persons of every joint account of [accounts], by identifier. The
/// persons of an account whose mode is off are left out.
Map<String, DoneBy> personsById(Iterable<Account> accounts) => {
  for (final a in accounts)
    if (a.kind == AccountKind.joint)
      for (final p in jointPeopleOf(a).people)
        p.id: (name: p.name, isMe: p.id == jointPeopleOf(a).me),
};
