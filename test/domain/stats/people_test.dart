import 'package:budget/domain/model/joint_people.dart';
import 'package:budget/domain/model/person.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/stats/monthly_trend.dart';
import 'package:budget/domain/stats/people_spending.dart';
import 'package:flutter_test/flutter_test.dart';

const JointPeople _people = (
  people: [
    Person(id: 'sam', name: 'Sam'),
    Person(id: 'lea', name: 'Léa'),
  ],
  me: 'sam',
);

Transaction _tx(
  String id,
  DateTime date,
  int cents, {
  String? person,
  String? category = 'cat-a',
  String? transferId,
}) => Transaction(
  id: id,
  accountId: 'acc-joint',
  date: date,
  amount: Money(cents),
  categoryId: category,
  label: id,
  source: TransactionSource.manual,
  transferId: transferId,
  personId: person,
);

final _today = DateTime(2026, 11, 27);

final _transactions = [
  _tx('may', DateTime(2026, 5, 31), -9999, person: 'sam'),
  _tx('jun-sam', DateTime(2026, 6, 1), -19000, person: 'sam'),
  _tx('jun-lea', DateTime(2026, 6, 15), -14000, person: 'lea'),
  _tx('jun-none', DateTime(2026, 6, 30), -9000),
  _tx('nov-sam', DateTime(2026, 11, 3), -6000, person: 'sam'),
  _tx(
    'nov-lea',
    DateTime(2026, 11, 5),
    -2500,
    person: 'lea',
    category: 'cat-b',
  ),
  _tx('nov-none', DateTime(2026, 11, 10), -1500, category: 'cat-b'),
  _tx(
    'nov-stranger',
    DateTime(2026, 11, 20),
    -700,
    person: 'bob',
    category: 'cat-c',
  ),
  _tx('nov-lea-a', DateTime(2026, 11, 21), -1000, person: 'lea'),
  _tx('nov-nocat', DateTime(2026, 11, 2), -300, category: null),
  _tx('nov-income', DateTime(2026, 11, 4), 99900, person: 'sam'),
  _tx(
    'nov-transfer',
    DateTime(2026, 11, 6),
    -7000,
    person: 'lea',
    transferId: 't1',
  ),
];

List<int> _cents(PeopleMonth m) => [m.me.cents, m.other.cents, m.unset.cents];

void main() {
  group('peopleMonths', () {
    test('the 6 months ending with today, oldest first', () {
      final months = peopleMonths(_transactions, _people, _today);

      expect(
        [for (final m in months) m.month],
        [
          DateTime(2026, 6),
          DateTime(2026, 7),
          DateTime(2026, 8),
          DateTime(2026, 9),
          DateTime(2026, 10),
          DateTime(2026, 11),
        ],
      );
    });

    test('months cross the year boundary', () {
      final months = peopleMonths(
        const <Transaction>[],
        _people,
        DateTime(2027, 2, 15),
      );

      expect(months.first.month, DateTime(2026, 9));
      expect(months.last.month, DateTime(2027, 2));
    });

    test('me, the other and unset; income and transfers are left out, a '
        'person foreign to the account is unset', () {
      final months = peopleMonths(_transactions, _people, _today);

      expect(_cents(months[0]), [19000, 14000, 9000]);
      expect(_cents(months[1]), [0, 0, 0]);
      expect(_cents(months[5]), [6000, 3500, 2500]);
      expect(months[5].total, const Money(12000));
    });

    test('« me » is the person of this phone', () {
      final JointPeople leaPhone = (people: _people.people, me: 'lea');

      final months = peopleMonths(_transactions, leaPhone, _today);

      expect(_cents(months[0]), [14000, 19000, 9000]);
    });

    test('each total is the one of the Trend tab for the same account', () {
      final months = peopleMonths(_transactions, _people, _today);
      final trend = monthlyTrend(
        _transactions,
        _today,
        forecast: const Money(0),
      );

      expect(
        [for (final m in months) m.total],
        [for (final m in trend) m.actual],
      );
    });
  });

  group('peopleDetail', () {
    test('categories of the month, biggest first, split by person', () {
      final detail = peopleDetail(_transactions, _people, DateTime(2026, 11));

      expect(
        [
          for (final c in detail.categories)
            if (c.categoryId != null)
              (
                c.categoryId,
                c.me.cents,
                c.other.cents,
                c.unset.cents,
                c.total.cents,
              ),
        ],
        [
          ('cat-a', 6000, 1000, 0, 7000),
          ('cat-b', 0, 2500, 1500, 4000),
          ('cat-c', 0, 0, 700, 700),
        ],
      );
    });

    test('unset expenses of the month, newest first', () {
      final detail = peopleDetail(_transactions, _people, DateTime(2026, 11));

      expect(
        [for (final t in detail.unset) t.id],
        ['nov-stranger', 'nov-none', 'nov-nocat'],
      );
    });

    test('a past month', () {
      final detail = peopleDetail(_transactions, _people, DateTime(2026, 6));

      expect([for (final t in detail.unset) t.id], ['jun-none']);
      expect(
        [for (final c in detail.categories) c.total],
        [const Money(42000)],
      );
    });

    test('a month without expense is empty', () {
      final detail = peopleDetail(_transactions, _people, DateTime(2026, 7));

      expect(detail.categories, isEmpty);
      expect(detail.unset, isEmpty);
    });
  });
}
