import '../domain/account_repository.dart';
import '../domain/model/account.dart';
import '../domain/model/joint_people.dart';

/// [a] with [joint] as its two persons.
Account withJointPeople(Account a, JointPeople joint) => Account(
  id: a.id,
  name: a.name,
  shortName: a.shortName,
  number: a.number,
  kind: a.kind,
  colorRef: a.colorRef,
  openingBalance: a.openingBalance,
  bankAccountUid: a.bankAccountUid,
  monthlyBudget: a.monthlyBudget,
  people: joint.people,
  myPersonId: joint.me,
);

/// Runs [write], an entry made by [personId] on [accountIds], storing in the
/// same transaction the persons of the joint account that names them if it
/// never stored any.
Future<void> writeNamingPerson(
  AccountRepository? accounts,
  String? personId,
  Iterable<String?> accountIds,
  Future<void> Function() write,
) {
  if (accounts == null || personId == null) return write();
  return accounts.inTransaction(() async {
    for (final id in accountIds.nonNulls) {
      final a = await accounts.getById(id);
      if (a == null || a.kind != AccountKind.joint || a.people.isNotEmpty) {
        continue;
      }
      final joint = jointPeopleOf(a);
      if (joint.people.any((p) => p.id == personId)) {
        await accounts.update(withJointPeople(a, joint));
      }
    }
    await write();
  });
}
